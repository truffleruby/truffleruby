/*
 * Copyright (c) 2026 TruffleRuby contributors.
 * Copyright (c) 2020-2025 Oracle and/or its affiliates.
 * This code is released under a tri EPL/GPL/LGPL license.
 * You can use it, redistribute it and/or modify it under the terms of the:
 *
 * Eclipse Public License version 2.0, or
 * GNU General Public License version 2, or
 * GNU Lesser General Public License version 2.1.
 */
#include <truffleruby-impl.h>

// GC, rb_gc_*

VALUE rb_tr_gc_guard(VALUE value) {
  rb_tr_up_rb_tr_gc_guard(value);
  return value;
}

void rb_global_variable(VALUE *address) {
  rb_gc_register_address(address);
}

void rb_gc_register_address(VALUE *address) {
  /* NOTE: this captures the value after the Init_ function returns and assumes the value does not change after that. */
  rb_tr_up_rb_gc_register_address(address);
}

void rb_gc_unregister_address(VALUE *address) {
  rb_tr_up_rb_gc_unregister_address(address);
}

// The VALUEs marked by the C mark function of a data object are collected in a native buffer, and
// passed to Java with a single upcall once the mark function returns, see rb_tr_run_marker().
// The buffer lives on the C stack of rb_tr_run_marker(), and only moves to the heap if it grows.

#define RB_TR_MARK_BUFFER_INLINE_CAPACITY 64

struct rb_tr_mark_buffer {
  VALUE *values;
  size_t size;
  size_t capacity;
  VALUE inline_values[RB_TR_MARK_BUFFER_INLINE_CAPACITY];
};

// The buffer of the mark function currently running on this thread, NULL if there is none
static __thread struct rb_tr_mark_buffer *rb_tr_mark_buffer = NULL;

struct rb_tr_run_marker_args {
  RUBY_DATA_FUNC dmark;
  void *data;
  VALUE object;
  struct rb_tr_mark_buffer *buffer;
};

static void rb_tr_mark_buffer_grow(struct rb_tr_mark_buffer *buffer) {
  size_t capacity = buffer->capacity * 2;
  VALUE *values;
  if (buffer->values == buffer->inline_values) {
    values = malloc(capacity * sizeof(VALUE));
    if (values != NULL) {
      memcpy(values, buffer->inline_values, buffer->size * sizeof(VALUE));
    }
  } else {
    values = realloc(buffer->values, capacity * sizeof(VALUE));
  }
  if (values == NULL) {
    rb_memerror();
  }
  buffer->values = values;
  buffer->capacity = capacity;
}

void rb_gc_mark(VALUE ptr) {
  struct rb_tr_mark_buffer *buffer = rb_tr_mark_buffer;
  // Immediates do not need to be kept alive. Outside of a mark function there is nothing to mark for.
  if (buffer == NULL || RB_IMMEDIATE_P(ptr) || ptr == Qfalse) {
    return;
  }
  if (RB_UNLIKELY(buffer->size == buffer->capacity)) {
    rb_tr_mark_buffer_grow(buffer);
  }
  buffer->values[buffer->size++] = ptr;
}

static void rb_tr_run_marker_body(VALUE arg) {
  struct rb_tr_run_marker_args *args = (struct rb_tr_run_marker_args *) arg;
  struct rb_tr_mark_buffer *buffer = args->buffer;
  args->dmark(args->data);
  if (buffer->size > 0) {
    rb_tr_up_rb_tr_set_marks(args->object, buffer->values, (long) buffer->size);
  }
}

void rb_tr_setjmp_wrapper_pointer1_to_void(void (*func)(VALUE arg), VALUE arg);

// Runs the mark function and sets the marked objects on the data object.
// Returns the number of marks, if 0 the caller needs to clear the marks of the object.
size_t rb_tr_run_marker(RUBY_DATA_FUNC dmark, void *data, VALUE object) {
  struct rb_tr_mark_buffer buffer;
  buffer.values = buffer.inline_values;
  buffer.size = 0;
  buffer.capacity = RB_TR_MARK_BUFFER_INLINE_CAPACITY;

  struct rb_tr_run_marker_args args = { dmark, data, object, &buffer };

  struct rb_tr_mark_buffer *previous = rb_tr_mark_buffer;
  rb_tr_mark_buffer = &buffer;
  // Returns normally if the mark function raises, the exception is then rethrown by Java when the downcall returns
  rb_tr_setjmp_wrapper_pointer1_to_void(rb_tr_run_marker_body, (VALUE) &args);
  rb_tr_mark_buffer = previous;

  size_t size = buffer.size;
  if (buffer.values != buffer.inline_values) {
    free(buffer.values);
  }
  return size;
}

void rb_gc_mark_locations(const VALUE *start, const VALUE *end) {
  const VALUE *value = start;

  while (value < end) {
    rb_gc_mark_maybe(*value);
    value++;
  }
}

void rb_gc_mark_movable(VALUE obj) {
  rb_gc_mark(obj);
}

void rb_gc_mark_maybe(VALUE ptr) {
  if (!RB_TYPE_P(ptr, T_NONE)) {
    rb_gc_mark(ptr);
  }
}

VALUE rb_gc_enable(void) {
  return rb_tr_up_rb_gc_enable();
}

VALUE rb_gc_disable(void) {
  return rb_tr_up_rb_gc_disable();
}

void rb_gc(void) {
  rb_tr_up_rb_gc();
}

VALUE rb_gc_latest_gc_info(VALUE key) {
  return rb_tr_up_rb_gc_latest_gc_info(key);
}

void rb_gc_adjust_memory_usage(ssize_t diff) {
  // No-op for now
  (void) diff; // To silence -Wunused-parameter
}

void rb_gc_register_mark_object(VALUE obj) {
  // No rb_tr_unwrap() here as the caller actually wants a ValueWrapper or a handle
  rb_tr_up_rb_gc_register_mark_object(obj);
}

void* rb_tr_read_VALUE_pointer(VALUE *pointer) {
  // No rb_tr_unwrap() here as the caller actually wants a ValueWrapper or a handle
  return *pointer;
}

int rb_during_gc(void) {
  return 0;
}
