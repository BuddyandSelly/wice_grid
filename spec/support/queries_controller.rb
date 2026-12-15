# The controller that stores and deletes saved queries, see
# "Saving Queries How-To" in the README.
class QueriesController < ActionController::Base
  include Wice::Controller

  save_wice_grid_queries
end
