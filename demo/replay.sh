#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
name=activeagent-ruby-llm-$$
cleanup() {
  docker rm -f "$name" >/dev/null 2>&1 || true
  docker image rm "$name" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT
snapshot=96eb6e192e8749cc978bc33af6a243469ad4e2d4
image=ruby:3.4.8-bookworm@sha256:414d93f64867bcb587aefa61cb77141a2464f0bb9cff30a05044c6341c0a9450
check() {
  echo "$1  $2" | (cd "$work" && shasum -a 256 -c -)
}
git archive --prefix=app/ "$snapshot" > "$work/source.tar"
git clone -q https://github.com/commitkin/demo-ruby-llm.git "$work/library"
curl -fsSL https://raw.githubusercontent.com/commitkin/commitkin/34b74c349ad058204e04d79dda40741d70c60a3c/runner/assets/suite.rb -o "$work/suite.rb"
check b4712fba230fb5871d257662fa06ee4629056d5a59610cad393c26689899ff59 suite.rb
curl -fsSL https://rubygems.org/gems/ruby_llm-2.1.1.gem -o "$work/release.gem"
check 2a59a6c100d1f7a5c5df7f3c392392c4430220ed936a34fdd34dd15954cc3573 release.gem
run=(docker run --platform linux/amd64 -v "$work/suite.rb:/suite.rb:ro" -v "$work/source.tar:/inputs/source.tar:ro")
"${run[@]}" --name "$name" "$image" bash -ec 'ruby /suite.rb prepare Gemfile.lock && rm -rf /work'
docker commit "$name" "$name"
run+=(--rm --network none)
mkdir "$work/build"
build() {
  git -C "$work/library" archive --prefix=library/ "$2" > "$work/source.tar"
  "${run[@]}" -v "$work/build:/output" "$name" ruby /suite.rb build ruby_llm.gemspec ruby_llm
  mv "$work/build/change.gem" "$work/$1.gem"
}
build parent 79f21b6db3f7779db74e55199afe7e9bbf0daad2
build candidate 030462cfaf6bef36b04ac0ea3d3e5be34c9947bc
attempt() {
  local gem=$1 helper=$2 expected=$3 result=0
  echo "=== $gem / $helper ==="
  git archive --prefix=app/ "$snapshot" > "$work/source.tar"
  if [[ "$helper" == fixed ]]; then
    tar xf "$work/source.tar" -C "$work"
    patch -d "$work/app" -p1 < "$work/app/demo/load-order.patch"
    check d60671862d59417a9b5992cb916ba18875980332f4302a17737d7a2cd37b7529 app/test/evals/support/ruby_llm_conversation_script.rb
    COPYFILE_DISABLE=1 tar cf "$work/source.tar" -C "$work" app
  fi
  "${run[@]}" -v "$work/$gem.gem:/inputs/change.gem:ro" -e 'COMMITKIN_COMMAND=["bundle","exec","rake","test"]' \
    "$name" ruby /suite.rb test Gemfile.lock ruby_llm > "$work/log" 2>&1 || result=$?
  cat "$work/log"
  echo "exit=$result"
  test "$result" = "$expected"
  grep -Fq "$(shasum -a 256 "$work/$gem.gem" | cut -d' ' -f1)" "$work/log"
  grep '^COMMITKIN_BUNDLE ' "$work/log" | cut -d'"' -f8 >> "$work/deps"
  if [[ "$expected" == 1 ]]; then
    grep -q '2 runs, 2 assertions, 2 failures, 0 errors, 0 skips' "$work/log"
    test "$(grep -Fc 'uninitialized constant RubyLLM::ActiveRecord::Record (NameError)' "$work/log")" = 2
  else
    grep -q '2 runs, 46 assertions, 0 failures, 0 errors, 0 skips' "$work/log"
  fi
}
attempt parent original 0
attempt candidate original 1
attempt candidate original 1
attempt release original 1
attempt candidate fixed 0
attempt release fixed 0
test "$(sort -u "$work/deps" | wc -l)" -eq 1
