describe 'saved queries' do
  let(:queries_controller) do
    QueriesController.new.tap do |instance|
      instance.request = ActionDispatch::TestRequest.create
      instance.params.merge!(grid_name: 'g')
    end
  end

  def rendered_json
    json = nil
    allow(queries_controller).to receive(:render) { |args| json = args[:json] }
    yield
    json
  end

  describe 'the routes' do
    it 'has a route to create a query' do
      expect(Rails.application.routes.url_helpers.create_serialized_query_path(grid_name: 'g'))
        .to eq '/wice_grid_serialized_queries/g'
    end

    it 'has a route to delete a query' do
      expect(Rails.application.routes.url_helpers.delete_serialized_query_path(grid_name: 'g', id: 7))
        .to eq '/wice_grid_serialized_queries/g/7'
    end
  end

  describe '#create_saved_query' do
    it 'stores the state of the grid under the given name' do
      queries_controller.params.merge!(query_name: 'my query', g: { f: { name: 'Ali' }, page: '2' })

      json = rendered_json { queries_controller.create_saved_query }

      query = WiceGridSerializedQuery.last
      expect(query.name).to eq 'my query'
      expect(query.grid_name).to eq 'g'
      expect(query.query['f']).to eq('name' => 'Ali')
      expect(json['notification_messages']).to eq Wice::NlMessage['query_saved_message']
    end

    it 'does not store the page of the grid' do
      queries_controller.params.merge!(query_name: 'my query', g: { page: '2' })

      rendered_json { queries_controller.create_saved_query }

      expect(WiceGridSerializedQuery.last.query).not_to have_key('page')
    end

    it 'stores an empty query when the grid has no state' do
      queries_controller.params.merge!(query_name: 'empty')

      rendered_json { queries_controller.create_saved_query }

      expect(WiceGridSerializedQuery.last.query).to eq({})
    end

    it 'reports the errors of an invalid query' do
      queries_controller.params.merge!(query_name: '')

      json = rendered_json { queries_controller.create_saved_query }

      expect(WiceGridSerializedQuery.count).to eq 0
      expect(json['error_messages']).to include('Please submit the name of the custom query')
    end

    it 'takes extra attributes for the query' do
      WiceGridSerializedQuery.create!(name: 'other', grid_name: 'g', query: {})
      queries_controller.params.merge!(query_name: 'with extra', extra: { grid_name: 'g' })

      rendered_json { queries_controller.create_saved_query }

      expect(WiceGridSerializedQuery.last.grid_name).to eq 'g'
    end
  end

  describe '#delete_saved_query' do
    let!(:query) { WiceGridSerializedQuery.create!(name: 'to delete', grid_name: 'g', query: {}) }

    it 'deletes the query' do
      queries_controller.params.merge!(id: query.id)

      json = rendered_json { queries_controller.delete_saved_query }

      expect(WiceGridSerializedQuery.exists?(query.id)).to be false
      expect(json['notification_messages']).to eq Wice::NlMessage['query_deleted_message']
    end

    it 'keeps the currently loaded query in the list' do
      current = WiceGridSerializedQuery.create!(name: 'current', grid_name: 'g', query: {})
      queries_controller.params.merge!(id: query.id, current: current.id)

      json = rendered_json { queries_controller.delete_saved_query }

      expect(json['query_list']).to include('current')
    end

    it 'does nothing for a query of another grid' do
      other = WiceGridSerializedQuery.create!(name: 'other grid', grid_name: 'other', query: {})
      queries_controller.params.merge!(id: other.id)

      rendered_json { queries_controller.delete_saved_query }

      expect(WiceGridSerializedQuery.exists?(other.id)).to be true
    end

    it 'reports an error when the query cannot be deleted' do
      queries_controller.params.merge!(id: query.id)
      allow(WiceGridSerializedQuery).to receive(:find_by_id_and_grid_name).and_return(query)
      allow(query).to receive(:destroy).and_return(false)
      errors = instance_double(ActiveModel::Errors, full_messages: ['cannot delete'])
      allow(query).to receive(:errors).and_return(errors)

      json = rendered_json { queries_controller.delete_saved_query }

      expect(json['error_messages']).to eq 'cannot delete'
    end
  end

  describe 'the panel in the view' do
    let!(:query) { WiceGridSerializedQuery.create!(name: 'a query', grid_name: 'g', query: {}) }

    it 'lists the saved queries' do
      html = view.saved_queries_panel(grid)

      expect(html).to include('a query')
      expect(html).to include('wice-grid-save-query-button')
    end

    it 'requires a grid' do
      expect { view.saved_queries_panel(Dummy.all) }
        .to raise_error(Wice::WiceGridArgumentError, /must be a WiceGrid instance/)
    end

    it 'rejects unknown options' do
      expect { view.saved_queries_panel(grid, no_such_option: 1) }.to raise_error(ArgumentError)
    end

    it 'takes extra parameters for the query' do
      html = view.saved_queries_panel(grid, extra_parameters: { user_id: 7 })

      expect(html).to include('extra%5Buser_id%5D')
    end

    it 'takes a block for additional inputs' do
      html = view.saved_queries_panel(grid) { ['<input name="extra[note]"/>', ['extra_note']] }

      expect(html).to include('extra[note]')
    end

    it 'marks the query the grid was loaded from' do
      loaded = grid(params: { g: { q: query.id } })

      expect(view.saved_queries_panel(loaded)).to include('wice-grid-query-load-link current')
    end

    it 'can turn the deletion confirmation off' do
      html = view.saved_queries_panel(grid, confirm: nil)

      expect(html).not_to include('data-wg-confirm')
    end
  end
end
