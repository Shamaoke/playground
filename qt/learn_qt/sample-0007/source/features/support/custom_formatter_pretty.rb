
require 'cucumber/formatter/pretty'

module Custom
  module Formatter
    class Pretty < Cucumber::Formatter::Pretty
      private def print_language_comment(_feature_line) = nil
    end
  end
end

