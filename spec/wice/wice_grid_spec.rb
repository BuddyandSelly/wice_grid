describe Wice::WiceGrid do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30)
    Dummy.create!(name: 'Bob', age: 40)
  end

  describe 'the model of the grid' do
    it 'takes an ActiveRecord class' do
      expect(grid.klass).to be Dummy
    end

    it 'takes a relation' do
      expect(grid(relation: Dummy.where(name: 'Alice')).klass).to be Dummy
    end

    it 'rejects a relation of anything else' do
      expect { grid(relation: double('relation', klass: String)) }
        .to raise_error(Wice::WiceGridArgumentError, /must be a Class derived from ActiveRecord::Base/)
    end
  end

  describe 'the name of the grid' do
    it 'takes a string' do
      expect(grid(name: 'orders').name).to eq 'orders'
    end

    it 'takes a symbol' do
      expect(grid(name: :orders).name).to eq 'orders'
    end

    it 'rejects anything else' do
      expect { grid(name: 1) }
        .to raise_error(Wice::WiceGridArgumentError, /should be a string or a symbol/)
    end

    it 'rejects characters that would not survive a query string' do
      expect { grid(name: 'my grid!') }
        .to raise_error(Wice::WiceGridArgumentError, /can only contain alphanumeruc characters/)
    end
  end

  describe 'the options of the grid' do
    it 'rejects unknown options' do
      expect { grid(no_such_option: true) }.to raise_error(ArgumentError)
    end

    it 'downcases the order direction' do
      expect(grid(order: 'name', order_direction: 'DESC').status[:order_direction]).to eq 'desc'
    end

    it 'accepts a symbol as the order direction' do
      expect(grid(order: 'name', order_direction: :desc).status[:order_direction]).to eq 'desc'
    end

    it 'rejects any other order direction' do
      expect { grid(order: 'name', order_direction: 'sideways') }
        .to raise_error(Wice::WiceGridArgumentError, /must be either 'asc' or 'desc'/)
    end

    it 'accepts a symbol as the order' do
      expect(grid(order: :name).status[:order]).to eq 'name'
    end

    it 'rejects a resultset callback that is neither a proc nor a symbol' do
      expect { grid(with_resultset: 'a string') }
        .to raise_error(Wice::WiceGridArgumentError, /must be either a Proc or Symbol/)
    end
  end

  describe 'ordering' do
    it 'orders by the given column' do
      names = grid_names(order: 'name', order_direction: 'desc')

      expect(names).to eq %w[Bob Alice]
    end

    # The column objects only exist while the grid renders, hence the block.
    def ordered_by_name_column?(instance)
      answer = nil
      render_grid(instance) do |g|
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
        answer = instance.ordered_by?(g['dummies.name'])
      end
      answer
    end

    it 'knows which column it is ordered by' do
      expect(ordered_by_name_column?(grid(order: 'name'))).to be true
    end

    it 'is not ordered by another column' do
      expect(ordered_by_name_column?(grid(order: 'age'))).to be false
    end

    it 'is ordered by nothing without an order' do
      expect(ordered_by_name_column?(grid)).to be_nil
    end

    it 'compares the qualified name of a column of another table' do
      instance = grid(include: :group, order: 'groups.name')
      answer = nil
      render_grid(instance) do |g|
        g.column(name: 'Group', attribute: 'name', assoc: :group) { |dummy| dummy.group&.name }
        answer = instance.ordered_by?(g['groups.name'])
      end

      expect(answer).to be true
    end

    it 'links the header to the opposite direction' do
      html = render_grid(grid(params: { g: { order: 'name', order_direction: 'asc' } }))

      expect(html).to include('g%5Border_direction%5D=desc')
    end

    it 'links the header to ascending when it is ordered descending' do
      html = render_grid(grid(params: { g: { order: 'name', order_direction: 'desc' } }))

      expect(html).to include('g%5Border_direction%5D=asc')
    end

    describe 'with a custom order' do
      it 'takes sql with a placeholder' do
        names = grid_names(order: 'name', custom_order: { 'dummies.name' => 'LENGTH(?)' })

        expect(names).to eq %w[Bob Alice]
      end

      it 'takes a proc' do
        custom_order = { 'dummies.name' => ->(column) { "LENGTH(#{column})" } }
        names = grid_names(order: 'name', custom_order: custom_order)

        expect(names).to eq %w[Bob Alice]
      end

      it 'rejects anything else' do
        expect { grid_names(order: 'name', custom_order: { 'dummies.name' => 1 }) }
          .to raise_error(Wice::WiceGridArgumentError, /invalid custom order/)
      end

      it 'takes the custom order of the column itself' do
        instance = grid(order: 'name')
        render_grid(instance) do |g|
          g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
          g['dummies.name'].custom_order = 'LENGTH(?)'
        end

        expect(instance.current_page_records.map(&:name)).to eq %w[Bob Alice]
      end
    end
  end

  describe 'columns of the grid' do
    it 'rejects a column that the table does not have' do
      expect { render_grid(grid) { |g| g.column(name: 'X', attribute: 'nonexistent') } }
        .to raise_error(Wice::WiceGridArgumentError, /is not found in table 'dummies'/)
    end

    it 'rejects a column that an associated table does not have' do
      expect do
        render_grid(grid(include: :group)) do |g|
          g.column(name: 'X', attribute: 'nonexistent', assoc: :group)
        end
      end.to raise_error(Wice::WiceGridArgumentError, /is not found in table 'groups'/)
    end
  end

  describe 'the records' do
    it 'refuses to hand out all records before the view helper ran' do
      expect { grid.all_pages_records }
        .to raise_error(Wice::WiceGridException, /only after the grid view helper/)
    end

    it 'refuses to hand out the current page before the view helper ran' do
      expect { grid.current_page_records }
        .to raise_error(Wice::WiceGridException, /only after the grid view helper/)
    end

    it 'hands out all records after the view helper ran' do
      instance = grid(per_page: 1)
      render_grid(instance)

      expect(instance.all_pages_records.map(&:name)).to eq %w[Alice Bob]
    end

    it 'hands out the records of the current page after the view helper ran' do
      instance = grid(per_page: 1)
      render_grid(instance)

      expect(instance.current_page_records.map(&:name)).to eq %w[Alice]
    end

    it 'counts the records' do
      instance = grid
      render_grid(instance)

      expect(instance.count).to eq 2
      expect(instance).not_to be_empty
    end
  end

  describe 'the resultset callbacks' do
    it 'calls a proc with the paginated resultset' do
      seen = nil
      render_grid(grid(with_paginated_resultset: ->(resultset) { seen = resultset.map(&:name) }))

      expect(seen).to eq %w[Alice Bob]
    end

    it 'calls a proc with the whole resultset' do
      seen = nil
      render_grid(grid(with_resultset: ->(relation) { seen = relation.map(&:name) }))

      expect(seen).to eq %w[Alice Bob]
    end

    it 'sends a symbol to the controller' do
      expect(controller).to receive(:handle_resultset).with(anything)

      render_grid(grid(with_resultset: :handle_resultset))
    end
  end

  describe 'the show all records mode' do
    it 'shows all records' do
      instance = grid(per_page: 1, params: { g: { pp: '2' } })
      render_grid(instance)

      expect(instance.current_page_records.map(&:name)).to eq %w[Alice Bob]
    end

    it 'falls back to pagination when there are too many records' do
      stub_const('Wice::Defaults::SHOW_ALL_ALLOWED_UP_TO', 1)
      instance = grid(per_page: 1, params: { g: { pp: '2' } })
      render_grid(instance)

      expect(instance.current_page_records.map(&:name)).to eq %w[Alice]
    end
  end

  describe 'the state of the grid' do
    it 'is a list of parameter and value pairs' do
      instance = grid(params: { g: { f: { name: 'Ali' } } })

      expect(instance.get_state_as_parameter_value_pairs)
        .to include(['g[f][name]', 'Ali'])
    end

    it 'includes the saved query it was loaded from' do
      query = WiceGridSerializedQuery.create!(name: 'q', grid_name: 'g', query: {})
      instance = grid(saved_query: query)

      expect(instance.get_state_as_parameter_value_pairs(true)).to include(['g[q]', query.id])
    end
  end

  describe 'a saved query' do
    let(:query) do
      WiceGridSerializedQuery.create!(name: 'q', grid_name: 'g', query: { 'f' => { 'name' => 'Ali' } })
    end

    it 'can be given as a record' do
      expect(grid_names(saved_query: query)).to eq %w[Alice]
    end

    it 'can be given as an id' do
      expect(grid_names(saved_query: query.id)).to eq %w[Alice]
    end

    it 'can be requested through the parameters' do
      expect(grid_names(params: { g: { q: query.id } })).to eq %w[Alice]
    end

    it 'replaces the filters of the request' do
      names = grid_names(saved_query: query, params: { g: { f: { name: 'Bob' } } })

      expect(names).to eq %w[Alice]
    end

    it 'clears the filters of the request when it has none' do
      empty = WiceGridSerializedQuery.create!(name: 'empty', grid_name: 'g', query: {})
      names = grid_names(saved_query: empty, params: { g: { f: { name: 'Bob' } } })

      expect(names).to eq %w[Alice Bob]
    end
  end

  describe 'the distinct values of a column' do
    # the column of a model, annotated the way the grid annotates it
    let(:name_column) do
      Dummy.columns.find { |column| column.name == 'name' }.dup.tap { |column| column.model = Dummy }
    end

    it 'collects them from the table' do
      expect(grid.distinct_values_for_column(name_column)).to eq [%w[Alice Alice], %w[Bob Bob]]
    end

    it 'skips blank values' do
      Dummy.create!(name: nil)

      expect(grid.distinct_values_for_column(name_column).flatten).not_to include(nil)
    end

    it 'collects them from the resultset' do
      expect(grid.distinct_values_for_column_in_resultset([:name]))
        .to eq [%w[Alice Alice], %w[Bob Bob]]
    end

    it 'skips nil values of the resultset' do
      Dummy.create!(name: nil)

      expect(grid.distinct_values_for_column_in_resultset([:name]).size).to eq 2
    end

    it 'keeps a two element array as label and value' do
      allow_any_instance_of(Dummy).to receive(:deep_send).and_return(%w[label value])

      expect(grid.distinct_values_for_column_in_resultset([:name])).to eq [%w[label value]]
    end

    it 'flattens a one element hash into label and value' do
      allow_any_instance_of(Dummy).to receive(:deep_send).and_return('label' => 'value')

      expect(grid.distinct_values_for_column_in_resultset([:name])).to eq [%w[label value]]
    end
  end
end
