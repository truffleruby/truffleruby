# Copyright (c) 2026 TruffleRuby contributors
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# 1. Redistributions of source code must retain the above copyright notice, this
#    list of conditions and the following disclaimer.
#
# 2. Redistributions in binary form must reproduce the above copyright notice,
#    this list of conditions and the following disclaimer in the documentation
#    and/or other materials provided with the distribution.
#
# 3. Neither the name of the copyright holder nor the names of its
#    contributors may be used to endorse or promote products derived from
#    this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
# FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
# CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
# OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

require_relative '../../ruby/optional/capi/spec_helper'

load_extension("truffleruby_data")

describe "TruffleRuby data objects" do
  before :each do
    @s = CApiTruffleRubyDataSpecs.new
  end

  it "let the free function of a data object access RTYPEDDATA of dead data objects not yet freed" do
    trees = 100
    children = trees * CApiTruffleRubyDataSpecs::TREE_CHILDREN
    freed_roots = @s.freed_roots
    freed_children = @s.freed_children

    trees.times do
      root = @s.new_tree(CApiTruffleRubyDataSpecs::TreeNode)
      root.children.size.should == CApiTruffleRubyDataSpecs::TREE_CHILDREN
    end

    # All data finalizers must run, the reference processor thread would have died with an internal error otherwise
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 30
    until @s.freed_roots - freed_roots == trees && @s.freed_children - freed_children == children
      break if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      GC.start
      sleep 0.01
    end

    (@s.freed_roots - freed_roots).should == trees
    (@s.freed_children - freed_children).should == children
  end

  it "keep marked objects alive when the mark function marks them in a different order" do
    store = CApiTruffleRubyDataSpecs::ValueStore.new

    3.times { |i| store.unshift("value #{i}") }

    store.values.should == ["value 2", "value 1", "value 0"]
  end

  it "keep many marked objects alive" do
    store = CApiTruffleRubyDataSpecs::ValueStore.new

    CApiTruffleRubyDataSpecs::ValueStore.gc_in_mark = false
    begin
      99.times { |i| store.unshift("value #{i}") }
    ensure
      CApiTruffleRubyDataSpecs::ValueStore.gc_in_mark = true
    end
    store.unshift("value 99")
    GC.start

    store.values.should == 99.downto(0).map { |i| "value #{i}" }
  end
end
