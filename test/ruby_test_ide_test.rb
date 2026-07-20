# frozen_string_literal: true

require 'tmpdir'

# The server derives WORKSPACE/TOKEN at load time — pin them before require
# so tests never touch a real project and can exercise the real auth gate
# (a fixed known token, not --no-auth, so AuthTest below is meaningful).
TEST_WORKSPACE = Dir.mktmpdir('ruby-test-ide-test')
ENV['RUBY_TEST_IDE_WORKSPACE'] = TEST_WORKSPACE
TEST_TOKEN = 'test-token-0123456789abcdef'
ENV['RUBY_TEST_IDE_TOKEN'] = TEST_TOKEN

require 'minitest/autorun'
require 'ruby_test_ide'

class SplitTargetTest < Minitest::Test
  def split(text) = RubyTestIDE.split_target(text)

  def test_simple_variable_receiver
    assert_equal ['t', 'st'], split('t.st')
  end

  def test_chained_call
    assert_equal ['t.strip', 'rev'], split('x = t.strip.rev')
  end

  def test_string_literal_receiver
    assert_equal ["'foo'", 'up'], split("x = 'foo'.up")
  end

  def test_array_index_receiver
    assert_equal ['arr[0]', 'e'], split('arr[0].e')
  end

  def test_method_call_receiver_with_args
    assert_equal ["w.summary('London')", 'start_with'],
                 split("w.summary('London').start_with")
  end

  def test_bare_prefix_has_no_receiver
    assert_equal [nil, 'pu'], split('pu')
  end

  def test_range_operator_is_not_a_method_call
    assert_equal [nil, 'b'], split('a..b')
  end

  def test_sigils_join_the_prefix
    assert_equal [nil, '@name'], split('@name')
    assert_equal [nil, '$stdout'], split('$stdout')
  end
end

class SyntaxDiagnosticsTest < Minitest::Test
  def test_valid_code_has_no_diagnostics
    assert_empty RubyTestIDE.syntax_diagnostics("t = 1\nputs t\n")
  end

  def test_missing_end_is_reported_with_a_line
    diags = RubyTestIDE.syntax_diagnostics("t = 1\nif t.nil?\nputs 1")
    refute_empty diags
    assert diags.all? { |d| d['line'].is_a?(Integer) && d['line'].positive? }
    assert diags.any? { |d| d['message'] =~ /end/i }
  end

  def test_bad_expression_reports_line_one
    diags = RubyTestIDE.syntax_diagnostics('x = .foo')
    assert_equal 1, diags.first['line']
  end
end

class WorkspacePathTest < Minitest::Test
  def test_resolves_inside_workspace
    assert_equal File.join(TEST_WORKSPACE, 'a/b.rb'), RubyTestIDE.workspace_path('a/b.rb')
  end

  def test_rejects_traversal
    assert_raises(ArgumentError) { RubyTestIDE.workspace_path('../outside.rb') }
    assert_raises(ArgumentError) { RubyTestIDE.workspace_path('a/../../outside.rb') }
  end

  def test_rejects_empty
    assert_raises(ArgumentError) { RubyTestIDE.workspace_path('') }
  end
end

class WorkspaceFilesTest < Minitest::Test
  def setup
    @dir = Dir.mktmpdir('ruby-test-ide-files-test', TEST_WORKSPACE)
    @rel = File.basename(@dir)
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def touch(*parts)
    path = File.join(@dir, *parts)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, '')
  end

  def listed
    RubyTestIDE.workspace_files.map { |f| f['path'] }.select { |p| p.start_with?("#{@rel}/") }
  end

  def test_lists_ruby_files_and_extensionless_ruby_filenames
    touch('main.rb')
    touch('lib', 'thing.rb')
    touch('Gemfile')
    touch('Rakefile')

    assert_equal ["#{@rel}/Gemfile", "#{@rel}/Rakefile", "#{@rel}/lib/thing.rb", "#{@rel}/main.rb"].sort, listed.sort
  end

  def test_hides_non_ruby_files
    touch('README.md')
    touch('Gemfile.lock')
    touch('.ruby_ide.yaml')
    touch('data.json')

    assert_empty listed
  end
end

class MergeObservationsTest < Minitest::Test
  def entry(calls:, returns:)
    { 'method' => 'm', 'owner' => 'C', 'file' => 'f', 'line' => 1,
      'calls' => calls, 'args' => { 'x' => { 'String' => '"a"' } }, 'returns' => returns }
  end

  def test_merges_dumps_from_multiple_processes
    files = [
      { 'C#m' => entry(calls: 2, returns: { 'Hash' => '{}' }) },
      { 'C#m' => entry(calls: 3, returns: { 'String' => '"s"' }) },
    ].map.with_index do |obs, i|
      path = File.join(TEST_WORKSPACE, "obs-#{i}.json")
      File.write(path, JSON.generate(obs))
      path
    end

    merged = RubyTestIDE.merge_observations(files)
    assert_equal 5, merged['C#m']['calls']
    assert_equal %w[Hash String].sort, merged['C#m']['returns'].keys.sort
  end

  def test_unreadable_dump_is_skipped
    good = File.join(TEST_WORKSPACE, 'obs-good.json')
    File.write(good, JSON.generate('C#m' => entry(calls: 1, returns: {})))
    bad = File.join(TEST_WORKSPACE, 'obs-bad.json')
    File.write(bad, 'not json')

    merged = RubyTestIDE.merge_observations([bad, good])
    assert_equal 1, merged['C#m']['calls']
  end
end

class WorkerRoundTripTest < Minitest::Test
  def test_completion_worker_round_trip
    result = RubyTestIDE.run_worker(
      { 'op' => 'complete', 'code_before' => "t = 'test'",
        'receiver' => 't', 'prefix' => 'st' }
    )
    names = result['items'].map { |i| i['name'] }
    assert_includes names, 'strip'
    assert_includes names, 'start_with?'
    assert_equal 'String', result['receiver_class']
  end

  def test_worker_timeout_kills_infinite_loops
    result = RubyTestIDE.run_worker({ 'op' => 'run', 'code' => 'loop {}' }, timeout: 2)
    assert result['timeout']
  end
end

class TokenMatchesTest < Minitest::Test
  def test_correct_token_matches
    assert RubyTestIDE.token_matches?(TEST_TOKEN)
  end

  def test_wrong_token_does_not_match
    refute RubyTestIDE.token_matches?('not-the-token')
  end

  def test_nil_and_empty_do_not_match
    refute RubyTestIDE.token_matches?(nil)
    refute RubyTestIDE.token_matches?('')
  end

  def test_different_length_does_not_match
    refute RubyTestIDE.token_matches?(TEST_TOKEN + 'x')
    refute RubyTestIDE.token_matches?(TEST_TOKEN[0..-2])
  end
end

# Exercises the real HTTP routing (auth gate, status codes, response
# shapes) via Server#route directly — no socket needed, since #initialize
# doesn't bind one (only #start does).
class ServerAuthTest < Minitest::Test
  def setup
    @server = RubyTestIDE::Server.new(0)
  end

  def route(verb, path, body = '', headers = {})
    @server.send(:route, verb, path, body, headers)
  end

  def test_health_is_exempt_from_auth
    status, = route('GET', '/health', '', {})
    assert_equal '200 OK', status
  end

  def test_vendor_assets_are_exempt_from_auth
    status, = route('GET', '/vendor/monaco/vs/loader.js', '', {})
    assert_equal '200 OK', status
  end

  def test_root_without_token_is_unauthorized
    status, ctype, = route('GET', '/', '', {})
    assert_equal '401 Unauthorized', status
    assert_match(/text\/plain/, ctype)
  end

  def test_api_without_token_is_unauthorized_json
    status, ctype, payload = route('POST', '/api/diagnostics', '{"code":"1"}', {})
    assert_equal '401 Unauthorized', status
    assert_match(/application\/json/, ctype)
    assert_match(/unauthorized/, JSON.parse(payload)['error'])
  end

  def test_root_with_correct_query_token_is_authorized_and_embeds_it
    status, _ctype, payload = route('GET', "/?token=#{TEST_TOKEN}", '', {})
    assert_equal '200 OK', status
    assert_includes payload, TEST_TOKEN
    refute_includes payload, '__RTI_TOKEN__'
  end

  def test_api_with_correct_header_token_is_authorized
    status, = route('POST', '/api/diagnostics', '{"code":"1"}',
                     { 'x-ruby-test-ide-token' => TEST_TOKEN })
    assert_equal '200 OK', status
  end

  def test_api_with_wrong_token_is_unauthorized
    status, = route('POST', '/api/diagnostics', '{"code":"1"}',
                     { 'x-ruby-test-ide-token' => 'wrong' })
    assert_equal '401 Unauthorized', status
  end

  # HTTP header names are case-insensitive; handle_client lowercases every
  # incoming header before route() sees it. Regression test for a real bug:
  # index.html sent 'X-RubyTestIDE-Token' (downcases to
  # "x-rubytestide-token", no internal hyphens) while server.rb checked for
  # "x-ruby-test-ide-token" — silently unauthorized on every real request,
  # invisible to route()-level tests that use the server's own literal on
  # both sides. This drives the exact header the client sends through the
  # real client-side header-name logic, not a hand-copied string.
  def test_client_and_server_agree_on_the_auth_header_name
    html = File.read(File.join(RubyTestIDE::Server::PUBLIC, 'index.html'))
    header_name = html[/AUTH_HEADERS = RTI_TOKEN \? \{ '([^']+)'/, 1]
    refute_nil header_name, "couldn't find AUTH_HEADERS in index.html — did it move/get renamed?"

    status, = route('POST', '/api/diagnostics', '{"code":"1"}', { header_name.downcase => TEST_TOKEN })
    assert_equal '200 OK', status,
                 "server didn't accept the header name (#{header_name.downcase.inspect}) the client actually sends"
  end
end
