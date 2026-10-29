require_relative "lib/llm_logs/version"

Gem::Specification.new do |spec|
  spec.name        = "llm_logs"
  spec.version     = LlmLogs::VERSION
  spec.authors     = ["Anton"]
  spec.summary     = "Rails engine for LLM logging and prompt management"
  spec.description = "Mountable Rails engine that provides hierarchical LLM call tracing and versioned prompt management with Mustache templates."
  spec.homepage    = "https://www.kopylov.net/blog/why-i-built-llmlogs.html"
  spec.license     = "MIT"

  spec.metadata["homepage_uri"]      = spec.homepage
  spec.metadata["source_code_uri"]   = "https://github.com/tonic20/llm_logs"
  spec.metadata["changelog_uri"]     = "https://github.com/tonic20/llm_logs/blob/main/CHANGELOG.md"

  spec.required_ruby_version = ">= 3.3"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "Rakefile", "README.md", "LICENSE.txt"]
  end

  spec.add_dependency "rails", "~> 8.0"
  spec.add_dependency "mustache", "~> 1.1"
  spec.add_dependency "kaminari", "~> 1.2"
  spec.add_dependency "diffy", "~> 3.4"
  spec.add_dependency "kramdown", "~> 2.5"
  spec.add_dependency "kramdown-parser-gfm", "~> 1.1"
  spec.add_dependency "ruby_llm", ">= 2.1", "< 3"

  spec.add_development_dependency "aws-eventstream"
  spec.add_development_dependency "webmock", "~> 3.0"
  spec.add_development_dependency "aws-sdk-bedrock", "~> 1.0"
  spec.add_development_dependency "aws-sdk-s3", "~> 1.0"
end
