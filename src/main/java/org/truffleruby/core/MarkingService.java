/*
 * Copyright (c) 2026 TruffleRuby contributors.
 * Copyright (c) 2018-2025 Oracle and/or its affiliates.
 * This code is released under a tri EPL/GPL/LGPL license.
 * You can use it, redistribute it and/or modify it under the terms of the:
 *
 * Eclipse Public License version 2.0, or
 * GNU General Public License version 2, or
 * GNU Lesser General Public License version 2.1.
 */
package org.truffleruby.core;

import java.util.Arrays;

import org.truffleruby.RubyLanguage;
import org.truffleruby.cext.CapturedException;
import org.truffleruby.cext.ValueWrapper;
import org.truffleruby.cext.ValueWrapperManager;
import org.truffleruby.extra.ffi.Pointer;

import com.oracle.truffle.api.CompilerDirectives.TruffleBoundary;
import com.oracle.truffle.api.nodes.Node;
import com.oracle.truffle.api.profiles.InlinedConditionProfile;

/** Class to provide GC marking and other facilities to keep objects alive for native extensions.
 *
 * Native extensions expect objects on the stack to be kept alive even when they have been stored in native structures
 * on the stack (e.g. pg keeps the VALUE of a ruby array in a structure on the stack, and places other objects in that
 * array to keep them alive). They also expect structs in objects with custom mark functions to keep marked objects
 * alive.
 *
 * Since we are not running on a VM that allows us to add custom mark functions to our garbage collector we keep objects
 * alive in 2 ways. Any object converted to a native handle can be kept alive by executing a
 * {@link MarkingServiceNodes.KeepAliveNode}. This will add the object to two lists, a list of all objects converted to
 * native during this call to a C extension function which will be popped when we return to Ruby code, and a fixed-sized
 * list of objects converted to native handles. When the latter of these two lists is full all mark functions will be
 * run the next time an object is added.
 *
 * Marker references only keep a week reference to their owning object to ensure they don't themselves stop the object
 * from being garbage collected. */
public final class MarkingService {

    private static final ValueWrapper[] EMPTY_WRAPPERS = new ValueWrapper[0];

    protected static final class ExtensionCallStackEntry {

        private final ExtensionCallStackEntry previous;
        /** The wrappers converted to native handles during the current C extension call, kept alive until the entry is
         * popped. Allocated eagerly since almost every downcall/upcall keeps at least one wrapper alive (e.g. the
         * receiver). Grown by KeepAliveNode, only preservedObjectsCount elements are set. */
        ValueWrapper[] preservedObjects = new ValueWrapper[8];
        int preservedObjectsCount = 0;
        private final boolean keywordsGiven;
        private Object specialVariables;
        private final Object block;
        private CapturedException capturedException;
        /** The objects to run the C mark functions of when the current C extension call exits. Like
         * {@link #preservedObjects} a growable array, but starting empty since most calls mark nothing. Grown by
         * {@link ExtensionCallStack#markOnExitObject}, only markOnExitObjectsCount elements are set. */
        ValueWrapper[] markOnExitObjects = EMPTY_WRAPPERS;
        int markOnExitObjectsCount = 0;

        private ExtensionCallStackEntry(
                ExtensionCallStackEntry previous,
                boolean keywordsGiven,
                Object specialVariables,
                Object block) {
            this.previous = previous;
            this.keywordsGiven = keywordsGiven;
            this.specialVariables = specialVariables;
            this.block = block;
            this.capturedException = null;
        }
    }

    public static final class ExtensionCallStack {

        ExtensionCallStackEntry current;

        public ExtensionCallStack(Object specialVariables, Object block) {
            current = new ExtensionCallStackEntry(null, false, specialVariables, block);
        }

        public void markOnExitObject(ValueWrapper value, InlinedConditionProfile sameObjectProfile,
                InlinedConditionProfile growProfile, Node node) {
            final ValueWrapper[] markOnExitObjects = current.markOnExitObjects;
            final int count = current.markOnExitObjectsCount;
            if (sameObjectProfile.profile(node, count > 0 && markOnExitObjects[count - 1] == value)) {
                return; // the common case of marking the same object repeatedly during a call
            }
            if (growProfile.profile(node, count == markOnExitObjects.length)) {
                growMarkOnExitObjects(value);
            } else {
                markOnExitObjects[count] = value;
                current.markOnExitObjectsCount = count + 1;
            }
        }

        @TruffleBoundary
        private void growMarkOnExitObjects(ValueWrapper value) {
            final ExtensionCallStackEntry entry = current;
            final ValueWrapper[] grown = Arrays
                    .copyOf(entry.markOnExitObjects, Integer.max(entry.markOnExitObjects.length * 2, 4));
            grown[entry.markOnExitObjectsCount] = value;
            entry.markOnExitObjects = grown;
            entry.markOnExitObjectsCount++;
        }

        public boolean hasMarkObjects() {
            return current.markOnExitObjectsCount > 0;
        }

        public void pop() {
            current = current.previous;
        }

        public void push(boolean keywordsGiven, Object specialVariables, Object block) {
            current = new ExtensionCallStackEntry(current, keywordsGiven, specialVariables, block);
        }

        public boolean areKeywordsGiven() {
            return current.keywordsGiven;
        }

        public Object getSpecialVariables() {
            return current.specialVariables;
        }

        public void setSpecialVariables(Object specialVariables) {
            current.specialVariables = specialVariables;
        }

        public CapturedException getException() {
            return current.capturedException;
        }

        public void setException(CapturedException capturedException) {
            current.capturedException = capturedException;
        }

        public Object getBlock() {
            return current.block;
        }
    }

    /** Returns the wrappers for the {@code count} VALUEs at {@code address}, which are the objects marked by a run of
     * the C mark function of a data object. Returns {@code oldMarks}, the wrappers of the previous run, if they are the
     * same, which is the common case and then needs no allocation and no handle lookup. {@code oldMarks} is never
     * modified: until the caller replaces it on the data object it is what keeps its wrappers alive, including while
     * the mark function runs. */
    @TruffleBoundary
    public static ValueWrapper[] updateMarks(ValueWrapper[] oldMarks, long address, int count,
            ValueWrapperManager valueWrapperManager, RubyLanguage language) {
        if (oldMarks == null) {
            if (count == 0) {
                return null;
            }
        } else if (sameMarks(oldMarks, address, count)) {
            return oldMarks;
        }

        final ValueWrapper[] marks = new ValueWrapper[count];
        int n = 0;
        for (int i = 0; i < count; i++) {
            final long handle = Pointer.rawReadLong(address + (long) i * Long.BYTES);
            // rb_gc_mark() already ignores immediates
            if (ValueWrapperManager.isTaggedObject(handle)) {
                // The handle of an object which was collected is ignored: when marking an object which is only
                // reachable via weak references the objects it marks may already be gone.
                final ValueWrapper wrapper = valueWrapperManager.getWrapperFromHandleMap(handle, true, language);
                if (wrapper != null) {
                    marks[n++] = wrapper;
                }
            }
        }
        return n == count ? marks : Arrays.copyOf(marks, n);
    }

    /** A wrapper in {@code oldMarks} is alive, so a VALUE equal to its handle is that wrapper. */
    private static boolean sameMarks(ValueWrapper[] oldMarks, long address, int count) {
        if (oldMarks.length != count) {
            return false;
        }
        for (int i = 0; i < count; i++) {
            if (oldMarks[i].handle != Pointer.rawReadLong(address + (long) i * Long.BYTES)) {
                return false;
            }
        }
        return true;
    }

}
