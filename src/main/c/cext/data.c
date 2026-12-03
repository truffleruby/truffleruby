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

// RData and RTypedData, rb_data_*, rb_typeddata_*

// struct RData

struct RData* rb_tr_rdata_create(RUBY_DATA_FUNC dmark, RUBY_DATA_FUNC dfree, void *data) {
  struct RData* result = calloc(1, sizeof(struct RData));
  result->dmark = dmark;
  result->dfree = dfree;
  result->data = data;
  return result;
}

struct RTypedData* rb_tr_rtypeddata_create(const rb_data_type_t *data_type, void *data) {
  struct RTypedData* result = calloc(1, sizeof(struct RTypedData));
  *(VALUE *)&result->type = (VALUE) data_type;
  result->data = data;
  return result;
}

void rb_tr_setjmp_wrapper_pointer1_to_void(void (*func)(VALUE arg), VALUE arg);
size_t rb_tr_run_marker(RUBY_DATA_FUNC dmark, void *data, VALUE object);
size_t rb_tr_setjmp_wrapper_pointer1_to_size_t(size_t (*func)(const void *arg), const void *arg);

// The run_marker functions return the number of marks, see rb_tr_run_marker()

size_t rb_tr_rdata_run_marker(struct RData* rdata, VALUE object) {
  void* data = rdata->data;
  RUBY_DATA_FUNC dmark = rdata->dmark;
  if (data != NULL && dmark != NULL) {
    return rb_tr_run_marker(dmark, data, object);
  } else {
    return 0;
  }
}

size_t rb_tr_rtypeddata_run_marker(struct RTypedData* rtypeddata, VALUE object) {
  void* data = rtypeddata->data;
  RUBY_DATA_FUNC dmark = RB_TR_RTYPEDDATA_STRUCT_TYPE(rtypeddata)->function.dmark;
  if (data != NULL && dmark != NULL) {
    return rb_tr_run_marker(dmark, data, object);
  } else {
    return 0;
  }
}

size_t rb_tr_rtypeddata_run_memsizer(struct RTypedData* rtypeddata) {
  void* data = rtypeddata->data;
  size_t (*dsize)(const void *) = RB_TR_RTYPEDDATA_STRUCT_TYPE(rtypeddata)->function.dsize;
  if (data != NULL && dsize != NULL) {
    return rb_tr_setjmp_wrapper_pointer1_to_size_t(dsize, data);
  } else {
    return 0;
  }
}

void rb_tr_rdata_run_finalizer(struct RData* rdata) {
  void* data = rdata->data;
  RUBY_DATA_FUNC dfree = rdata->dfree;
  if (data != NULL) {
    if (dfree == RUBY_DEFAULT_FREE) {
      ruby_xfree(data);
    } else if (dfree != NULL) {
      rb_tr_setjmp_wrapper_pointer1_to_void(dfree, data);
    }
  }
  // Also free the struct RData
  free(rdata);
}

void rb_tr_rtypeddata_run_finalizer(struct RTypedData* rtypeddata) {
  void* data = rtypeddata->data;
  RUBY_DATA_FUNC dfree = RB_TR_RTYPEDDATA_STRUCT_TYPE(rtypeddata)->function.dfree;
  if (data != NULL) {
    if (dfree == RUBY_DEFAULT_FREE) {
      ruby_xfree(data);
    } else if (dfree != NULL) {
      rb_tr_setjmp_wrapper_pointer1_to_void(dfree, data);
    }
  }  // Also free the struct RTypedData
  free(rtypeddata);
}

// The data field is at the same offset in struct RData and struct RTypedData
void* rb_tr_rdata_data(struct RData *rdata) {
  return rdata->data;
}

// The upcalls also mark the object on call exit if it has a marker.
// They also work for a dead object whose free function did not run yet,
// which the free function of another object may access, like on CRuby.

struct RData* rb_tr_rdata(VALUE object) {
  return rb_tr_up_RDATA(object);
}

struct RTypedData* rb_tr_rtypeddata(VALUE object) {
  return rb_tr_up_RTYPEDDATA(object);
}

bool rb_tr_rtypeddata_p(VALUE obj) {
  return rb_tr_up_RTYPEDDATA_P(obj);
}

#undef rb_data_object_wrap
VALUE rb_data_object_wrap(VALUE klass, void *data, RUBY_DATA_FUNC dmark, RUBY_DATA_FUNC dfree) {
  return rb_tr_up_rb_data_object_wrap(klass, data, dmark, dfree);
}

VALUE rb_data_object_zalloc(VALUE klass, size_t size, RUBY_DATA_FUNC dmark, RUBY_DATA_FUNC dfree) {
  void *data = ruby_xcalloc(1, size);
  return rb_data_object_wrap(klass, data, dmark, dfree);
}

// Typed data

VALUE rb_data_typed_object_wrap(VALUE ruby_class, void *data, const rb_data_type_t *data_type) {
  return rb_tr_up_rb_data_typed_object_wrap(ruby_class, data, (void *) data_type, (void *) data_type->function.dmark, (void *) data_type->function.dfree, (void *) data_type->function.dsize);
}

VALUE rb_data_typed_object_zalloc(VALUE ruby_class, size_t size, const rb_data_type_t *data_type) {
  void *data = ruby_xcalloc(1, size);
  return rb_data_typed_object_wrap(ruby_class, data, data_type);
}

VALUE rb_data_typed_object_make(VALUE ruby_class, const rb_data_type_t *type, void **data_pointer, size_t size) {
  TypedData_Make_Struct0(result, ruby_class, void, size, type, *data_pointer);
  return result;
}

void *rb_check_typeddata(VALUE value, const rb_data_type_t *expected_type) {
  struct RTypedData* typed_data = RTYPEDDATA(value);
  // NOTE: this function is used on every access to typed data so it should remain fast.
  // RB_TYPE_P(value, T_DATA) is already checked by `RTYPEDDATA(value)`, see Truffle::CExt.RTYPEDDATA().
  // RTYPEDDATA_P(value) is already checked implicitly by `typed_data->type` which would return `nil` if not `RTYPEDDATA_P`.
  const rb_data_type_t *actual_type = RB_TR_RTYPEDDATA_STRUCT_TYPE(typed_data);
  if (RB_LIKELY(actual_type == expected_type)) {
    return typed_data->data;
  }

  if (!rb_typeddata_inherited_p(actual_type->parent, expected_type)) {
    rb_raise(rb_eTypeError, "wrong argument type %"PRIsVALUE" (expected %s)", rb_obj_class(value), expected_type->wrap_struct_name);
  }
  return typed_data->data;
}

int rb_typeddata_inherited_p(const rb_data_type_t *child, const rb_data_type_t *parent) {
  while (child) {
    if (child == parent) {
      return 1;
    }
    child = child->parent;
  }
  return 0;
}

int rb_typeddata_is_kind_of(VALUE obj, const rb_data_type_t *data_type) {
  return RB_TYPE_P(obj, T_DATA) &&
    RTYPEDDATA_P(obj) &&
    rb_typeddata_inherited_p(RTYPEDDATA_TYPE(obj), data_type);
}
