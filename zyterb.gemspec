Gem::Specification.new do |spec|
  spec.name          = "zyterb"
  spec.version       = "0.1.0"
  spec.authors       = ["Zyterb Author"]
  spec.email         = ["author@example.com"]

  spec.summary       = "A zero-dependency Ruby client for the Zyte API"
  spec.description   = "Simple Ruby client to extract data and take screenshots using Zyte API."
  spec.homepage      = "https://github.com/getletterpress/zyterb"
  spec.license       = "MIT"

  spec.files         = Dir["lib/**/*", "README.md"]
  spec.require_paths = ["lib"]

  spec.required_ruby_version = Gem::Requirement.new(">= 2.5.0")
end
