require 'bundler/setup'
require 'simplecov'

SimpleCov.start do
  enable_coverage :branch
  primary_coverage :branch

  # Everything the gem ships has to be covered, whether it was loaded or not -
  # except the generator templates, which are files for the host application.
  cover 'lib/**/*.rb'
  skip 'lib/generators/'

  minimum_coverage line: 100, branch: 100
end

require 'rspec'
require 'support/rails_app'
require 'support/database'
require 'support/dummies_controller'
require 'support/queries_controller'
require 'support/additional_column_processors'
require 'support/grid_helpers'

RSpec.configure do |config|
  config.example_status_persistence_file_path = '.rspec_status'

  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.order = :random

  config.include GridHelpers

  # The specs share one in-memory database, so every example runs in a
  # transaction that is rolled back afterwards.
  config.around do |example|
    ActiveRecord::Base.transaction do
      example.run
      raise ActiveRecord::Rollback
    end
  end
end
