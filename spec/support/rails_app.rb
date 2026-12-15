require 'rails'
require 'action_controller/railtie'
require 'action_view/railtie'
require 'active_record'
require 'csv'
require 'kaminari'

$LOAD_PATH.unshift(File.expand_path('../../lib', __dir__))
require 'wice_grid'

# WiceGrid is a Rails engine, and its initializers are what wire the grid into
# ActionView, ActionController and ActiveRecord. The specs therefore run inside
# a minimal Rails application instead of monkey patching those pieces by hand.
module WiceGridSpec
  class Application < Rails::Application
    config.eager_load = false
    config.logger = Logger.new(File::NULL)
    config.secret_key_base = 'wice-grid-specs'
    config.root = __dir__
    config.hosts.clear
  end
end

# The configuration the generator installs, so that the defaults the gem ships
# are the ones under test.
load File.expand_path('../../lib/generators/wice_grid/templates/wice_grid_config.rb', __dir__)

Rails.application.initialize!

# Loading ActionView::Base runs the :action_view load hook, which is what makes
# the grid view helpers, the column processors and the saved query model
# available - in an application that happens as soon as anything is rendered.
require 'action_view/base'

Rails.application.routes.draw do
  resources :dummies
  Wice.define_routes(self, 'queries')
  root to: 'dummies#index'
end
