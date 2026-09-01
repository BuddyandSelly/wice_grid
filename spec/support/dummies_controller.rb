# The controller the specs render grids in. Top level, so that Rails looks for
# its partials in dummies/ and not in a namespace of the specs.
class DummiesController < ActionController::Base
  include Wice::Controller

  def index; end

  # for the :with_resultset and :with_paginated_resultset callbacks
  def handle_resultset(resultset); end
end
