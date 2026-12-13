task :test do
  # Remove the runner's random installation prefix from subprocess backtraces
  # so two otherwise identical failures can be compared.
  IO.popen([RbConfig.ruby, "-Itest", "test/evals/ruby_llm_conversation_test.rb", "--verbose", "--seed", "587"], err: [:child, :out]) do |io|
    io.each_line { |line| puts line.gsub(%r{/tmp/commitkin-gem-[^/]+/gems/}, "gems/") }
  end
  exit($?.exitstatus || 1)
end
