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

import org.truffleruby.cext.CapturedException;
import org.truffleruby.cext.ValueWrapper;
import org.truffleruby.core.array.ArrayUtils;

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
        private Object[] marks = null;
        private int marksIndex = 0;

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

    public void startMarking(ExtensionCallStack stack, Object[] oldMarks) {
        if (oldMarks == null) {
            stack.current.marks = ArrayUtils.EMPTY_ARRAY;
        } else {
            stack.current.marks = oldMarks;
        }
        stack.current.marksIndex = 0;
    }

    @TruffleBoundary
    public void addMark(ExtensionCallStack stack, Object obj) {
        final Object[] marks = stack.current.marks;
        final int index = stack.current.marksIndex;

        if (index == marks.length) {
            stack.current.marks = ArrayUtils.grow(marks, Integer.max(marks.length * 2, 1));
        } else if (marks[index] != null && marks[index] != obj) {
            // `marks` is still the previous mark list here: startMarking() reuses it as the buffer, and it is also
            // what the Layouts.MARKED_OBJECTS_IDENTIFIER property of the data object being marked refers to until
            // set_mark_list_on_object replaces it. That property is the only thing keeping the previously marked
            // wrappers alive while the mark function runs. Overwriting the slot would therefore let a GC collect a
            // wrapper the mark function hasn't reached yet, so the marks go into a copy from here on and the
            // previous list is left untouched, still referenced by the property.
            stack.current.marks = new Object[marks.length];
            ArrayUtils.copyPrefix(marks, stack.current.marks, index);
        }

        stack.current.marks[index] = obj;
        stack.current.marksIndex = index + 1;
    }

    @TruffleBoundary
    public Object[] finishMarking(ExtensionCallStack stack) {
        if (stack.current.marksIndex != stack.current.marks.length) {
            for (int i = stack.current.marksIndex; i < stack.current.marks.length; i++) {
                stack.current.marks[i] = null;
            }
        }
        Object[] result = stack.current.marks;
        stack.current.marks = null;
        return result;
    }

}
