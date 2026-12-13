require "minitest/autorun"
require "active_support"
require "active_support/test_case"
require "digest"

spec = Gem.loaded_specs.fetch("ruby_llm")
model = File.join(spec.full_gem_path, "lib/ruby_llm/active_record/model.rb")
puts RUBY_DESCRIPTION
puts "Bundle: #{Gem.loaded_specs.values.map(&:full_name).sort.join(" ")}"
puts "Model: #{model} sha256=#{Digest::SHA256.file(model)}"
puts "Conversation helper sha256=#{Digest::SHA256.file("test/evals/support/ruby_llm_conversation_script.rb")}"
