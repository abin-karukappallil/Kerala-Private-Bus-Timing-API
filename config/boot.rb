ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.
# Bootsnap's default cache is inside the app directory, which is read-only on Vercel.
require "bootsnap/setup" unless ENV["VERCEL"] == "1"
