# frozen_string_literal: true

# RubyIDE type observer.
#
# Preloaded (via RUBYOPT="-r.../observer.rb") into every ruby process a
# "learn" command starts — rspec, minitest, rake, a plain script, and any
# ruby subprocess those spawn (RUBYOPT is inherited). Framework-agnostic:
# it doesn't run tests, it only watches methods defined under
# RUBY_IDE_OBS_ROOT while the host process does whatever it does, then dumps
# {method => {args, returns, samples, calls}} to a JSON file in
# RUBY_IDE_OBS_DIR at exit.
#
# Registered before the host's own code loads, so its at_exit runs AFTER
# minitest/rspec autorun hooks (at_exit is LIFO) — observations include the
# full test run. Every path is rescued: this file must never be the reason
# a user's test suite fails.

begin
  ruby_ide_root = ENV['RUBY_IDE_OBS_ROOT'].to_s
  ruby_ide_dir = ENV['RUBY_IDE_OBS_DIR'].to_s
  unless ruby_ide_root.empty? || ruby_ide_dir.empty?
    require 'json'

    ruby_ide_class_of = ->(obj) { ::Kernel.instance_method(:class).bind_call(obj).to_s }
    ruby_ide_inspect = lambda do |val|
      s = val.inspect
      s.length > 140 ? "#{s[0, 139]}…" : s
    rescue Exception # rubocop:disable Lint/RescueException
      '(uninspectable)'
    end

    ruby_ide_observations = {}
    # The entry script's path can be relative (`ruby test/foo_test.rb`);
    # expand once per distinct path, not per event.
    ruby_ide_path_cache = {}
    ruby_ide_in_root = lambda do |path|
      ruby_ide_path_cache.fetch(path) do
        ruby_ide_path_cache[path] =
          if path.start_with?('<', '(') # <internal:hash>, (eval), (irb)…
            false
          else
            begin
              File.expand_path(path).start_with?(ruby_ide_root)
            rescue StandardError
              false
            end
          end
      end
    end

    ruby_ide_tp = TracePoint.new(:call, :return) do |t|
      path = t.path.to_s
      next unless ruby_ide_in_root.call(path)

      begin
        entry = ruby_ide_observations["#{t.defined_class}##{t.method_id}"] ||= {
          'method' => t.method_id.to_s, 'owner' => t.defined_class.to_s,
          'file' => path, 'line' => t.lineno, 'calls' => 0,
          'args' => {}, 'returns' => {}
        }
        if t.event == :call
          entry['calls'] += 1
          b = t.binding
          t.parameters.each do |_type, pname|
            next unless pname.is_a?(Symbol)

            begin
              val = b.local_variable_get(pname)
            rescue StandardError
              next
            end
            slot = entry['args'][pname.to_s] ||= {}
            slot[ruby_ide_class_of.call(val)] ||= ruby_ide_inspect.call(val) if slot.size < 4
          end
        else
          slot = entry['returns']
          slot[ruby_ide_class_of.call(t.return_value)] ||= ruby_ide_inspect.call(t.return_value) if slot.size < 4
        end
      rescue Exception # rubocop:disable Lint/RescueException
        # observation must never break the host process
      end
    end
    ruby_ide_tp.enable

    at_exit do
      ruby_ide_tp.disable
      File.write(
        File.join(ruby_ide_dir, "obs-#{Process.pid}-#{Time.now.to_f.to_s.tr('.', '')}.json"),
        JSON.generate(ruby_ide_observations.first(2000).to_h)
      )
    rescue Exception # rubocop:disable Lint/RescueException
      nil
    end
  end
rescue Exception # rubocop:disable Lint/RescueException
  nil
end
