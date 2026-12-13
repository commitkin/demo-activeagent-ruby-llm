# ActiveAgent’s standalone RubyLLM conversation tests

[Replay PR](https://github.com/commitkin/demo-ruby-llm/pull/1) · [Commitkin check](https://github.com/commitkin/demo-ruby-llm/pull/1/checks?check_run_id=151176338187) · [Comparison](demo/evidence/comparison.log) · [Local controls](demo/evidence/control.log)

RubyLLM gave four Active Record models a shared superclass on September 20. It updated the Railtie to load that class first. ActiveAgent’s standalone test script mirrored the old load order and stopped at `class Model < Record`. Each of the two tests then failed because the subprocess never printed its replay. The result is specific to the test helper. We did not run the Rails application or exercise a live model.

## Source mapping

| Upstream | Demo |
| --- | --- |
| [RubyLLM parent a96ecd9009d6](https://github.com/crmne/ruby_llm/commit/a96ecd9009d6291d7b405a3e1f0b282add6d3e78) | [79f21b6db3f7](https://github.com/commitkin/demo-ruby-llm/commit/79f21b6db3f7779db74e55199afe7e9bbf0daad2) |
| [RubyLLM fc66b9f0ab40](https://github.com/crmne/ruby_llm/commit/fc66b9f0ab403fcaec630e0773f44ece6f078015) | [030462cfaf6b](https://github.com/commitkin/demo-ruby-llm/commit/030462cfaf6bef36b04ac0ea3d3e5be34c9947bc) |
| [ActiveAgent 247e5bb4f839](https://github.com/activeagents/activeagent/tree/247e5bb4f8395f2d2da4fe83200a3cf28c0aa61c) | [96eb6e192e87](https://github.com/commitkin/demo-activeagent-ruby-llm/tree/96eb6e192e8749cc978bc33af6a243469ad4e2d4) |
| [ActiveAgent #587](https://github.com/activeagents/activeagent/pull/587) | [Only the helper diff](demo/load-order.patch) from [c21783dceca6](https://github.com/activeagents/activeagent/commit/c21783dceca67880ebbad8bf299d05cc73d10750) |

The producer includes the gemspec, package files and all other files touched by the change. Both lib trees match upstream and the complete 12-file diff has stable patch ID `2178b87499154b18814f8966b96ab4426c10e131`. Both builds identify as 2.0.0. GitHub’s proposed merge `e9ca2099766b` has the same tree as the demo head.

The [tests](test/evals/ruby_llm_conversation_test.rb), [subprocess](test/evals/support/ruby_llm_conversation_script.rb) and evals library are unchanged from ActiveAgent. One case compares messages and stored records. The other checks records during an upgrade with deliberately inconsistent legacy columns. Both use WebMock responses and in-memory SQLite. The helper disables HTTP and uses a dummy value. Test containers have networking disabled and receive no provider credentials.

## Environment and results

Run `bash demo/replay.sh` with Docker, Git, curl, patch, shasum and tar. It downloads and verifies the Commitkin Ruby adapter and the [published 2.1.1 gem](https://rubygems.org/gems/ruby_llm/versions/2.1.1), prepares the locked bundle once, and runs each attempt in a fresh offline container. It checks the patched file against the merged helper’s SHA-256.

The focused Gemfile retains the RubyLLM ~> 2.0 requirement and locks 2.1.1 for discovery. We reconstructed dependencies for the two tests, including event_stream_parser for the September builds. The harness uses Active Support and Minitest in place of the full dummy app boot. The Rake task runs the original file with a fixed seed and strips random temporary gem directory prefixes from output. Ruby is 3.4.8 on x86-64 Linux with Bundler 2.6.9. The runner verifies the installed path and archive. Dependency digests stay constant within a prepared environment and can differ across installations.

| Packaged gem | Original script | Corrected load order |
| --- | --- | --- |
| Parent | 46 assertions passed | — |
| Candidate | Both tests failed twice with the same NameError | 46 assertions passed |
| Published 2.1.1 | Both tests failed with the same NameError | 46 assertions passed |

The candidate and [v2.1.1](https://github.com/crmne/ruby_llm/tree/a40182daea7d370ce7837436a29e22aabd5467f2) share the same model file. The script loads record first and includes the other new files when present. Only this test script changed for each control. No test skipped. The separate RubyLLM 1.x Faraday fix is outside this replay.
