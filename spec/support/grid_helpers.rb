# Builders for the pieces a grid needs: a controller with request parameters, a
# view to render into, and the grid itself.
module GridHelpers
  # One controller per example. Request parameters can be added at any point,
  # also through #grid with the :params option, and a grid reads them when it is
  # built.
  def controller(params = {})
    @controller ||= ::DummiesController.new.tap do |instance|
      instance.request = ActionDispatch::TestRequest.create
      instance.request.path_parameters = { controller: 'dummies', action: 'index' }
      instance.params.merge!(controller: 'dummies', action: 'index')
    end
    @controller.params.merge!(params) unless params.empty?
    @controller
  end

  def view
    @view ||= controller.view_context
  end

  # @param opts [Hash] options for Wice::WiceGrid, see its initializer
  def grid(opts = {})
    params = opts.delete(:params) || {}
    relation = opts.delete(:relation) || Dummy
    Wice::WiceGrid.new(relation, controller(params), { name: 'g' }.merge(opts))
  end

  # The filter parameters of a grid named 'g'.
  def filter_params(filters)
    { g: { f: filters } }
  end

  # Renders a grid - which is what declares its columns, and with them their
  # filters - and returns the names of the records it selected.
  def grid_names(opts = {}, &block)
    instance = grid(opts)
    render_grid(instance, {}, &block)
    instance.resultset.map(&:name)
  end

  # Renders a grid the way a view does, and returns the HTML.
  def render_grid(grid_instance = grid, opts = {}, &block)
    block ||= ->(g) { g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name } }
    view.grid(grid_instance, opts, &block).to_s
  end
end
