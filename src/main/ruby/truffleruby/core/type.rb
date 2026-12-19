# frozen_string_literal: true

# Copyright (c) 2007-2015, Evan Phoenix and contributors
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# * Redistributions of source code must retain the above copyright notice, this
#   list of conditions and the following disclaimer.
# * Redistributions in binary form must reproduce the above copyright notice
#   this list of conditions and the following disclaimer in the documentation
#   and/or other materials provided with the distribution.
# * Neither the name of Rubinius nor the names of its contributors
#   may be used to endorse or promote products derived from this software
#   without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE
# FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
# CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
# OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

# Copyright (c) 2011, Evan Phoenix
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# * Redistributions of source code must retain the above copyright notice, this
#   list of conditions and the following disclaimer.
# * Redistributions in binary form must reproduce the above copyright notice
#   this list of conditions and the following disclaimer in the documentation
#   and/or other materials provided with the distribution.
# * Neither the name of the Evan Phoenix nor the names of its contributors
#   may be used to endorse or promote products derived from this software
#   without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE
# FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
# CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
# OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

# The Type module provides facilities for accessing various "type" related
# data about an object, as well as providing type coercion methods. These
# facilities are independent of the object and thus are more robust in the
# face of ad hoc monkeypatching.

##
# Namespace for coercion functions between various ruby objects.

module Truffle
  module Type
    def self.object_respond_to_no_built_in?(obj, name, include_private = false)
      meth = Primitive.vm_method_lookup obj, name
      !Primitive.nil?(meth) && !Primitive.vm_method_is_basic?(meth)
    end

    def self.check_funcall_callable(obj, name)
      # TODO BJF Review rb_method_call_status
      Primitive.vm_method_lookup obj, name
    end

    # MRI conversion macros and functions

    # See Primitive.rb_num2int, Primitive.rb_num2long, Primitive.convert_with_to_int which are not defined as methods for efficiency

    def self.rb_num2uint(val)
      num = Primitive.rb_num2long(val)
      check_uint(num)
      num
    end

    # MRI: NUM2MODET, which is NUM2USHORT or NUM2UINT depending on the size of mode_t.
    # Not rb_num2ulong, which wraps values above LONG_MAX to negative longs that the range checks would accept.
    def self.rb_num2mode_t(val)
      mode = Primitive.rb_num2long(val)
      mode_t = Truffle::Config['platform.typedef.mode_t']
      if mode_t == 'ushort'
        check_ushort(mode)
      elsif mode_t == 'uint'
        check_uint(mode)
      else
        raise "unsupported mode_t: #{mode_t}"
      end
      mode
    end

    def self.rb_num2ulong(val)
      raise TypeError, 'no implicit conversion of nil into Integer' if Primitive.nil? val

      if Primitive.is_a?(val, Integer)
        if Primitive.integer_fits_into_long?(val)
          val
        else
          rb_big2ulong(val)
        end
      elsif Primitive.is_a?(val, Float)
        # Like MRI, raise a RangeError rather than the FloatDomainError of Float#to_int. NaN fails both comparisons.
        unless val >= Truffle::Platform::LONG_MIN && val <= Truffle::Platform::ULONG_MAX
          raise RangeError, "float #{sprintf('%-.10g', val)} out of range of integer"
        end
        rb_num2ulong(val.to_int)
      else
        rb_num2ulong(Primitive.convert_with_to_int(val))
      end
    end

    def self.rb_num2dbl(val)
      raise TypeError, 'no implicit conversion of nil into Float' if Primitive.nil? val

      if Primitive.is_a?(val, Float)
        val
      elsif Primitive.is_a?(val, Integer)
        val.to_f
      elsif Primitive.is_a?(val, Rational)
        val.to_f
      elsif Primitive.true?(val) || Primitive.false?(val) || Primitive.is_a?(val, String)
        raise TypeError, "no implicit conversion of #{to_class_name(val)} into Float"
      else
        rb_num2dbl(rb_to_f(val))
      end
    end

    def self.rb_big2dbl(val)
      val.to_f
    end

    def self.rb_big2ulong(val)
      check_ulong(val)
      Primitive.integer_ulong_from_bignum(val)
    end

    def self.rb_to_f(val)
      if Primitive.is_a?(val, Float)
        val
      else
        res = convert_type(val, Float, :to_f, true)
        unless Primitive.is_a?(res, Float)
          conversion_mismatch(val, Float, :to_f, res)
        end
        res
      end
    end

    # Fallback for Primitive.{rb_to_int, rb_num2int, rb_num2long}
    def self.rb_to_int_fallback(val)
      rb_convert_type_fallback(val, Integer, :to_int)
    end

    def self.conversion_mismatch(obj, cls, meth, res)
      oc = Primitive.class(obj)
      raise TypeError, "can't convert #{oc} into #{cls} (#{oc}##{meth} gives #{to_class_name(res)})"
    end

    def self.fits_into_int?(val)
      Primitive.is_a?(val, Integer) && Primitive.integer_fits_into_int?(val)
    end

    def self.fits_into_long?(val)
      Primitive.is_a?(val, Integer) && Primitive.integer_fits_into_long?(val)
    end

    def self.check_uint(val)
      unless Primitive.integer_fits_into_uint?(val)
        raise RangeError, "integer #{val} too #{val < 0 ? 'small' : 'big'} to convert to 'uint'"
      end
    end

    # Like MRI, also accepts negative values of the signed type, which wrap around.
    def self.check_ushort(val)
      unless val >= -0x8000 && val <= 0xffff
        raise RangeError, "integer #{val} too #{val < 0 ? 'small' : 'big'} to convert to 'ushort'"
      end
    end

    def self.check_ulong(val)
      unless Primitive.integer_fits_into_ulong?(val)
        raise RangeError, "integer #{val} too #{val < 0 ? 'small' : 'big'} to convert to 'ulong'"
      end
    end

    def self.rb_check_to_integer(val, meth)
      if Primitive.is_a?(val, Integer)
        val
      else
        v = convert_type(val, Integer, meth, false)
        if Primitive.is_a?(v, Integer)
          v
        else
          nil
        end
      end
    end

    def self.rb_check_to_float(val)
      return nil if !Primitive.is_a?(val, Numeric)
      if Primitive.is_a?(val, Float)
        val
      else
        v = convert_type(val, Float, :to_f, false)
        if Primitive.is_a?(v, Float)
          v
        else
          nil
        end
      end
    end

    # Try to coerce obj to cls using meth.
    # Similar to Primitive.convert_type but returns nil if conversion fails.
    def self.rb_check_convert_type(obj, cls, meth)
      if Primitive.is_a?(obj, cls)
        obj
      else
        v = convert_type(obj, cls, meth, false)
        if Primitive.nil? v
          nil
        elsif !Primitive.is_a?(v, cls)
          conversion_mismatch(obj, cls, meth, v)
        else
          v
        end
      end
    end

    # Fallback for Primitive.convert_type
    def self.rb_convert_type_fallback(obj, cls, meth)
      v = convert_type(obj, cls, meth, true)
      conversion_mismatch(obj, cls, meth, v) unless Primitive.is_a?(v, cls)
      v
    end

    # MRI: Check_Type / rb_check_type
    def self.rb_check_type(obj, cls)
      unless Primitive.is_a?(obj, cls)
        raise TypeError, "wrong argument type #{to_class_name(obj)} (expected #{cls})"
      end
      obj
    end

    # MRI: rb_path_to_class
    # Each constant in the path is looked up only in its enclosing module and #const_missing is never called, so the
    # path can safely come from untrusted input (e.g., marshaled data).
    def self.rb_path_to_class(path)
      raise ArgumentError, 'invalid class path encoding (non ASCII)' unless path.encoding.ascii_compatible?

      if path.empty? || path.start_with?('#')
        raise ArgumentError, "can't retrieve anonymous class #{path}"
      end

      # Like MRI, a single trailing '::' is ignored, but any other empty name is undefined.
      names = path.split('::', -1)
      names.pop if names.size > 1 && names.last.empty?

      mod = Object
      names.each do |name|
        mod = Primitive.module_const_search(mod, name)
        raise ArgumentError, "undefined class/module #{path}" if Primitive.undefined?(mod)
        raise TypeError, "#{path} does not refer to class/module" unless Primitive.is_a?(mod, Module)
      end
      mod
    end

    def self.rb_bool_expected(value, arg_name)
      return if Primitive.false?(value) || Primitive.true?(value)

      raise ArgumentError, "expected true or false as #{arg_name}: #{value}"
    end

    def self.to_class_name(object)
      case object
      when nil
        'nil'
      when true
        'true'
      when false
        'false'
      else
        Primitive.class(object).name
      end
    end

    IMPLICIT_CONVERSION_METHODS = [:to_int, :to_ary, :to_str, :to_sym, :to_hash, :to_proc, :to_io]

    def self.conversion_error_message(obj, cls, meth)
      message = IMPLICIT_CONVERSION_METHODS.include?(meth) ? 'no implicit conversion of' : "can't convert"
      "#{message} #{to_class_name(obj)} into #{cls}"
    end

    def self.convert_type(obj, cls, meth, raise_on_error)
      r = check_funcall(obj, meth)
      if Primitive.undefined?(r)
        if raise_on_error
          raise TypeError, conversion_error_message(obj, cls, meth)
        else
          nil
        end
      else
        r
      end
    end

    def self.check_funcall(recv, meth, args = [])
      if Truffle::Interop.foreign?(recv)
        if recv.respond_to?(meth)
          recv.__send__(meth, *args)
        else
          undefined
        end
      else
        respond = check_funcall_respond_to?(recv, meth, true)
        if respond == 0
          undefined
        elsif check_funcall_callable(recv, meth)
          recv.__send__(meth, *args)
        else
          check_funcall_missing(recv, meth, args, respond, true)
        end
      end
    end

    def self.check_funcall_respond_to?(obj, meth, priv)
      # TODO Review BJF vm_respond_to
      if object_respond_to_no_built_in?(obj, :respond_to?, true)
        if obj.__send__(:respond_to?, meth, true)
          1
        else
          0
        end
      else
        -1
      end
    end

    def self.check_funcall_missing(recv, meth, args, respond, priv = false)
      ret = basic_obj_respond_to_missing(recv, meth, priv)
      respond_to_missing = !Primitive.undefined?(ret)
      if respond_to_missing and !ret
        undefined
      elsif object_respond_to_no_built_in?(recv, :method_missing, true)
        begin
          recv.__send__(:method_missing, meth, *args)
        rescue NoMethodError
          # TODO BJF usually more is done here
          if Primitive.vm_method_lookup recv, meth
            ret = false
          else
            ret = respond_to_missing
          end
          if ret
            raise
          else
            undefined
          end
        end
      else
        undefined
      end
    end

    def self.basic_obj_respond_to_missing(obj, mid, priv)
      if object_respond_to_no_built_in?(obj, :respond_to_missing?, true)
        obj.__send__(:respond_to_missing?, mid, priv)
      else
        undefined
      end
    end

    ##
    # Uses the logic of [Array, Hash, String].try_convert.
    #
    def self.try_convert(obj, cls, meth)
      if Primitive.is_a?(obj, cls)
        obj
      elsif !obj.respond_to?(meth)
        nil
      else
        execute_try_convert(obj, cls, meth)
      end
    end

    def self.execute_try_convert(obj, cls, meth)
      ret = obj.__send__(meth)

      if Primitive.nil?(ret) || Primitive.is_a?(ret, cls)
        ret
      else
        conversion_mismatch(obj, cls, meth, ret)
      end
    end

    # Specific coercion methods

    def self.coerce_to_comparison(a, b)
      if cmp = (a <=> b)
        cmp
      else
        raise ArgumentError, "comparison of #{a.inspect} with #{b.inspect} failed"
      end
    end

    INT_MIN = -2147483648
    INT_MAX = 2147483647

    def self.coerce_to_float(obj)
      case obj
      when Float
        obj
      when Numeric
        Primitive.convert_type obj, Float, :to_f
      else
        raise TypeError, conversion_error_message(obj, Float, :to_f)
      end
    end

    def self.coerce_to_regexp(pattern, quote = false)
      if Primitive.is_a?(pattern, Regexp)
        pattern
      else
        pattern = Primitive.convert_with_to_str(pattern)
        pattern = Regexp.quote(pattern) if quote
        Primitive.regexp_compile pattern, 0
      end
    end
    Primitive.always_split singleton_class, :coerce_to_regexp

    def self.coerce_to_encoding(obj)
      case obj
      when Encoding
        obj
      else
        Encoding.find Primitive.convert_with_to_str(obj)
      end
    end

    def self.coerce_to_path(obj, check_null = true)
      path = coerce_to_path_keep_encoding(obj, check_null)
      coerce_path_encoding(path)
    end

    # MRI: FilePathValue/rb_get_path
    def self.coerce_to_path_keep_encoding(obj, check_null = true)
      if Primitive.is_a?(obj, String)
        path = obj
      else
        if Primitive.respond_to? obj, :to_path, false
          obj = obj.to_path
        end

        path = Primitive.convert_with_to_str(obj)
      end

      unless path.encoding.ascii_compatible?
        raise Encoding::CompatibilityError, "path name must be ASCII-compatible (#{path.encoding.name})"
      end
      check_null_safe(path) if check_null
      path
    end

    # MRI: rb_str_encode_ospath
    def self.coerce_path_encoding(path)
      return path unless Truffle::Platform.darwin?

      encoding = path.encoding
      return path if encoding == Encoding::UTF_8 || encoding == Encoding::BINARY

      path.encode(Encoding::UTF_8)
    end

    # Convert an object to Symbol (e.g. a method name).
    # Non-Symbol values are converted to String with #to_str. If it couldn't be converted - TypeError is raised.
    # Uses the logic of rb_check_id/rb_check_string_type/rb_check_convert_type_with_id
    def self.coerce_to_symbol(object)
      return object if Primitive.is_a?(object, Symbol)

      string = Truffle::Type.rb_check_convert_type(object, String, :to_str)
      if Primitive.nil?(string)
        raise TypeError, "#{object.inspect} is not a symbol nor a string"
      end

      string.to_sym
    end

    def self.symbol_or_string_to_symbol(obj)
      case obj
      when Symbol
        obj
      when String
        sym = obj.to_sym
        raise TypeError, "#to_sym didn't return a symbol" unless Primitive.is_a?(sym, Symbol)
        sym
      else
        raise TypeError, "#{obj.inspect} is not a symbol"
      end
    end

    # MRI: num_exact() in time.c
    def self.coerce_to_exact_num(obj)
      if Primitive.is_a? obj, Integer
        obj
      # MRI: test to_int method availability to reject non-Numeric objects such as String,
      # Time, etc which have to_r method.
      elsif Primitive.respond_to?(obj, :to_int, false) and rational = rb_check_convert_type(obj, Rational, :to_r)
        rational
      elsif integer = rb_check_convert_type(obj, Integer, :to_int)
        integer
      else
        raise TypeError, "can't convert #{Primitive.class(obj)} into an exact number"
      end
    end

    # String helpers

    def self.check_null_safe(string)
      raise ArgumentError, 'string contains null byte' if string.include? "\0"
      string
    end

    def self.binary_string(string)
      string.force_encoding Encoding::BINARY
    end

    def self.external_string(string)
      string.force_encoding Encoding.default_external
    end

    # Misc

    def self.rb_inspect(val)
      str = Truffle::Type.rb_obj_as_string(val.inspect)
      result_encoding = Encoding.default_internal || Encoding.default_external
      if str.ascii_only? || (result_encoding.ascii_compatible? && str.encoding == result_encoding)
        str
      else
        Primitive.string_escape str
      end
    end

    def self.rb_obj_as_string(obj)
      if Primitive.is_a?(obj, String)
        obj
      else
        str = obj.to_s
        if Primitive.is_a?(str, String)
          str
        else
          Primitive.rb_any_to_s(obj)
        end
      end
    end

    def self.check_arity(arg_count, min, max)
      if arg_count < min || (max != -1 && arg_count > max)
        raise ArgumentError, arity_error_string(arg_count, min, max)
      end
    end

    def self.arity_error_string(arg_count, min, max)
      case
      when min == max
        'wrong number of arguments (given %d, expected %d)' % [arg_count, min]
      when max == -1
        'wrong number of arguments (given %d, expected %d+)' % [arg_count, min]
      else
        'wrong number of arguments (given %d, expected %d..%d)' % [arg_count, min, max]
      end
    end

    def self.is_special_const?(object)
      # Avoid calling methods on object since it might be a foreign object
      Primitive.is_a?(object, NilClass) || Primitive.is_a?(object, TrueClass) || Primitive.is_a?(object, FalseClass) || Primitive.is_a?(object, Symbol) || Truffle::Type.fits_into_long?(object)
    end

    def self.rb_str_symname_p?(string)
      unless string.ascii_only?
        encoding = string.encoding
        return false unless encoding.ascii_compatible? && string.valid_encoding?
        return false if (Encoding.default_internal || Encoding.default_external) != encoding
        string.each_codepoint { |codepoint| return false unless Primitive.character_printable?(codepoint, encoding) }
      end

      case string
      when /\A(\$|@@?)(?:[a-zA-Z_]|[^\x00-\x7f])(?:[a-zA-Z_\d]|[^\x00-\x7f])*\z/, # Variable names
           /\A(?:[a-zA-Z_]|[^\x00-\x7f])(?:[a-zA-Z_\d]|[^\x00-\x7f])*[=?!]?\z/, # Method names
           /\A\$(-(?:[a-zA-Z_\d]|[^\x00-\x7f])|[+~:?<_\/'"$.,`!;\\=*>&@]|\d+)\z/, # Special global variables
           /\A([|^&\/%~`!]|!=|!~|<<|>>|<=>|===?|=~|[<>]=?|[+-]@?|\*\*?|\[\]=?)\z/ # Operators
        true
      else
        false
      end
    end
  end
end
