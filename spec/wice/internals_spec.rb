describe 'the internals of a grid' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30)
  end

  describe 'the default scope of the model' do
    it 'is ignored by default' do
      expect(grid_names).to eq %w[Alice]
    end

    it 'is used when the grid is asked to' do
      expect(grid_names(use_default_scope: true)).to eq %w[Alice]
    end
  end

  describe 'the generated ActiveRecord options' do
    it 'are built once' do
      instance = grid
      render_grid(instance)
      before = instance.ar_options

      instance.send(:form_ar_options)

      expect(instance.ar_options).to be before
    end

    it 'are not remembered when asked to forget them' do
      instance = grid

      instance.send(:form_ar_options, forget_generated_options: true)

      expect(instance.instance_variable_get(:@ar_options_formed)).to be_falsey
    end
  end

  describe 'the resultset callbacks as a block' do
    it 'takes a block for the paginated resultset' do
      instance = grid
      seen = nil
      instance.with_paginated_resultset { |resultset| seen = resultset.map(&:name) }
      render_grid(instance)

      expect(seen).to eq %w[Alice]
    end

    it 'takes a block for the whole resultset' do
      instance = grid
      seen = nil
      instance.with_resultset { |relation| seen = relation.map(&:name) }
      render_grid(instance)

      expect(seen).to eq %w[Alice]
    end
  end

  describe 'the state of the grid' do
    it 'knows what it is ordered by' do
      expect(grid(order: 'name').ordered_by).to eq 'name'
    end

    it 'can dump its state for debugging' do
      expect(grid.dump_status).to include('status:')
    end
  end

  describe 'the show all records mode' do
    it 'stays in it below the allowed limit' do
      Dummy.create!(name: 'Bob')
      stub_const('Wice::Defaults::SHOW_ALL_ALLOWED_UP_TO', 100)

      instance = grid(per_page: 1, params: { g: { pp: '2' } })
      render_grid(instance)

      expect(instance.current_page_records.size).to eq 2
    end
  end

  describe '#filtered_by' do
    it 'is empty without filters' do
      expect(grid.filtered_by).to eq []
    end
  end

  describe Wice::TableColumnMatrix do
    let(:matrix) { described_class.new }

    it 'initializes the columns of a model only once' do
      matrix.default_model_class = Dummy
      columns = matrix[Dummy]

      matrix.default_model_class = Dummy

      expect(matrix[Dummy]).to be columns
    end
  end

  describe 'the saved queries panel' do
    it 'shows the description of a query' do
      WiceGridSerializedQuery.create!(name: 'q', grid_name: 'g', query: {},
                                      description: 'the important one')

      expect(view.saved_queries_panel(grid)).to include('the important one')
    end

    it 'leaves out an empty description' do
      WiceGridSerializedQuery.create!(name: 'q', grid_name: 'g', query: {}, description: '')

      expect(view.saved_queries_panel(grid)).not_to include('<i>')
    end
  end

  describe '#wice_grid_custom_filter_params' do
    it 'rejects a model that is neither a class nor a string' do
      expect { controller.send(:wice_grid_custom_filter_params, attribute: 'name', value: 'x', model: 1) }
        .to raise_error(Wice::WiceGridArgumentError, /can be either a class or a string/)
    end
  end
end
