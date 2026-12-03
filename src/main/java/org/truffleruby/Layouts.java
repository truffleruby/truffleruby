/*
 * Copyright (c) 2026 TruffleRuby contributors.
 * Copyright (c) 2015-2025 Oracle and/or its affiliates.
 * This code is released under a tri EPL/GPL/LGPL license.
 * You can use it, redistribute it and/or modify it under the terms of the:
 *
 * Eclipse Public License version 2.0, or
 * GNU General Public License version 2, or
 * GNU Lesser General Public License version 2.1.
 */
package org.truffleruby;

import com.oracle.truffle.api.object.HiddenKey;

public abstract class Layouts {

    public static final int FROZEN_FLAG = 1;
    /** Only used for RubyString. Set by rb_str_locktmp() and cleared by rb_str_unlocktmp(), while the String bytes are
     * accessed directly and the String must not be modified, e.g. by IO::Buffer.for(string) or a C extension. */
    public static final int LOCKED_FLAG = 2;

    // Standard identifiers

    public static final HiddenKey OBJECT_ID_IDENTIFIER = new HiddenKey("object_id"); // long
    public static final HiddenKey OBJECT_LOCK = new HiddenKey("object_lock"); // ReentrantLock
    public static final HiddenKey ASSOCIATED_IDENTIFIER = new HiddenKey("associated"); // Pointer[]
    public static final HiddenKey FINALIZER_REF_IDENTIFIER = new HiddenKey("finalizerRef"); // FinalizerReference
    public static final HiddenKey DATA_OBJECT_FINALIZER_REF_IDENTIFIER = new HiddenKey("data_object_finalizerRef"); // FinalizerReference
    public static final HiddenKey MARKED_OBJECTS_IDENTIFIER = new HiddenKey("marked_objects"); // ValueWrapper[]
    public static final HiddenKey ALLOCATION_TRACE_IDENTIFIER = new HiddenKey("allocation_trace"); // AllocationTrace

}
