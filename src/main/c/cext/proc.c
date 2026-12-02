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

// Proc, rb_proc_*

VALUE rb_proc_new(rb_block_call_func_t func, VALUE callback_arg) {
  return rb_tr_up_rb_proc_new(func, (void*)callback_arg);
}

VALUE rb_proc_call(VALUE self, VALUE args) {
  return rb_tr_up_rb_proc_call(self, args);
}

VALUE rb_proc_call_kw(VALUE recv, VALUE args, int kw_splat) {
  return rb_funcallv_kw(recv, rb_intern("call"), RARRAY_LENINT(args), RARRAY_PTR(args), kw_splat);
}

VALUE rb_proc_call_with_block(VALUE recv, int argc, const VALUE *argv, VALUE proc) {
  return rb_funcall_with_block(recv, rb_intern("call"), argc, argv, proc);
}

VALUE rb_proc_call_with_block_kw(VALUE recv, int argc, const VALUE *argv, VALUE proc, int kw_splat) {
  return rb_funcall_with_block_kw(recv, rb_intern("call"), argc, argv, proc, kw_splat);
}

int rb_proc_arity(VALUE self) {
  return rb_tr_up_send0_i_arity(self);
}

VALUE rb_proc_lambda_p(VALUE self) {
  return rb_tr_up_send0_lambda_p(self);
}

VALUE rb_obj_is_proc(VALUE proc) {
  return rb_obj_is_kind_of(proc, rb_cProc);
}
