describe 'the grid view helpers' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30)
  end

  describe '#dump_filter_parameters_as_hidden_fields' do
    it 'renders the state of the grid as hidden fields' do
      html = view.dump_filter_parameters_as_hidden_fields(grid(params: filter_params(name: 'Ali')))

      expect(html).to include('name="g[f][name]"')
      expect(html).to include('type="hidden"')
    end

    it 'requires a grid' do
      expect { view.dump_filter_parameters_as_hidden_fields(Dummy.all) }
        .to raise_error(Wice::WiceGridArgumentError, /must be a WiceGrid instance/)
    end
  end

  describe '#filter_state_as_hash' do
    it 'returns the filters of the grid' do
      state = view.filter_state_as_hash(grid(params: filter_params(name: 'Ali')))

      expect(state['g']['f']['name']).to eq 'Ali'
    end
  end

  describe '#filter_and_order_state_as_hash' do
    it 'returns the filters and the order of the grid' do
      instance = grid(params: { g: { f: { name: 'Ali' }, order: 'name', order_direction: 'desc' } })

      state = view.filter_and_order_state_as_hash(instance)

      expect(state['g']).to include('order' => 'name', 'order_direction' => 'desc')
    end
  end

  describe '#dump_state' do
    it 'renders the state for debugging' do
      expect(view.dump_state(grid(params: filter_params(name: 'Ali')))).to include('g[f][name]')
    end
  end

  describe '#scaffolded_grid' do
    it 'builds a column for every column of the table' do
      html = view.scaffolded_grid(grid)

      expect(html).to include('Name', 'Age', 'Born on')
    end

    it 'rejects attributes matching a regexp' do
      html = view.scaffolded_grid(grid, reject_attributes: /^(id|created_at|updated_at)$/)

      expect(html).not_to include('Created at')
    end

    it 'rejects attributes with a proc' do
      html = view.scaffolded_grid(grid, reject_attributes: ->(column) { column != 'name' })

      expect(html).to include('Name')
      expect(html).not_to include('Age')
    end

    it 'requires a grid' do
      expect { view.scaffolded_grid(Dummy.all) }
        .to raise_error(Wice::WiceGridArgumentError, /must be a WiceGrid instance/)
    end
  end

  describe '#render_grid' do
    it 'renders a grid that was defined before' do
      instance = grid
      view.define_grid(instance) { |g| g.column(name: 'Name', attribute: 'name') { |d| d.name } }

      expect(view.render_grid(instance)).to include('Alice')
    end

    it 'returns the path of the csv file after a csv export' do
      instance = grid(params: { g: { export: 'csv' } }, enable_export_to_csv: true)
      view.define_grid(instance) { |g| g.column(name: 'Name', attribute: 'name') { |d| d.name } }

      path = view.render_grid(instance)
      instance.csv_tempfile.close

      expect(File.read(path)).to include('Name')
    end

    it 'refuses to render a grid that was not defined' do
      expect { view.render_grid(grid) }
        .to raise_error(Wice::WiceGridException, /without 'define_grid' before/)
    end
  end

  describe 'detached filters' do
    def define_grid_with_detached_filter(instance = grid)
      view.define_grid(instance) do |g|
        g.column(name: 'Name', attribute: 'name', detach_with_id: :name_filter) { |dummy| dummy.name }
      end
      instance
    end

    it 'renders the filter outside of the grid' do
      instance = define_grid_with_detached_filter

      expect(view.grid_filter(instance, :name_filter)).to include('name="g[f][name]"')
    end

    it 'is not part of the grid itself' do
      instance = define_grid_with_detached_filter

      expect(view.render_grid(instance)).not_to include('name="g[f][name]"')
    end

    it 'requires a grid' do
      expect { view.grid_filter(Dummy.all, :name_filter) }
        .to raise_error(Wice::WiceGridArgumentError, /must be a WiceGrid instance/)
    end

    it 'has to be used after the grid was defined' do
      expect { view.grid_filter(grid, :name_filter) }
        .to raise_error(Wice::WiceGridArgumentError, /before 'grid'/)
    end

    it 'complains about an unknown filter key' do
      instance = define_grid_with_detached_filter

      expect { view.grid_filter(instance, :no_such_filter) }
        .to raise_error(Wice::WiceGridException, /No filter with Detached ID/)
    end

    it 'renders an empty string for a missing filter of a blank slate' do
      empty = grid(relation: Dummy.where(name: 'nothing'))
      view.define_grid(empty) do |g|
        g.blank_slate 'nothing here'
        g.column(name: 'Name', attribute: 'name', detach_with_id: :name_filter) { |dummy| dummy.name }
      end

      expect(view.grid_filter(empty, :no_such_filter)).to include('wg-detached-filter')
    end
  end

  describe 'the cell block' do
    it 'rejects an array with more than two elements' do
      expect do
        render_grid(grid) { |g| g.column(name: 'Name') { |dummy| [dummy.name, {}, 'too much'] } }
      end.to raise_error(Wice::WiceGridArgumentError, /expected to contain 2 elements only/)
    end

    it 'rejects a second element that is not a hash' do
      expect do
        render_grid(grid) { |g| g.column(name: 'Name') { |dummy| [dummy.name, 'not a hash'] } }
      end.to raise_error(Wice::WiceGridArgumentError, /second element is expected to be a/)
    end

    it 'appends a class given as a string key' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name') { |dummy| [dummy.name, { 'class' => 'from-string-key' }] }
      end

      expect(html).to include('from-string-key')
    end
  end

  describe 'an action column' do
    it 'renders checkboxes for the records' do
      html = render_grid(grid) do |g|
        g.action_column(html: { class: 'actions' })
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('type="checkbox"')
    end

    it 'can select all records at once' do
      html = render_grid(grid) do |g|
        g.action_column(select_all_buttons: true)
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('select-all')
    end

    it 'can select all records with a checkbox' do
      html = render_grid(grid) do |g|
        g.action_column(select_all_buttons: true, html_check_box: true)
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('wg-select-all')
    end

    it 'takes a block deciding which records get a checkbox' do
      alice = Dummy.first
      bob = Dummy.create!(name: 'Bob')
      html = render_grid(grid) do |g|
        g.action_column { |dummy| dummy.name == 'Alice' }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include(%(value="#{alice.id}"))
      expect(html).not_to include(%(value="#{bob.id}"))
    end

    it 'allows only one of them' do
      expect do
        render_grid(grid) do |g|
          g.action_column
          g.action_column
        end
      end.to raise_error(Wice::WiceGridException, /only one action column/)
    end

    it 'checks the boxes of the selected records' do
      dummy = Dummy.first
      html = render_grid(grid(params: { g: { selected: [dummy.id.to_s] } })) do |g|
        g.action_column
        g.column(name: 'Name', attribute: 'name') { |d| d.name }
      end

      expect(html).to include('checked="checked"')
    end
  end

  describe 'the title of a grid' do
    it 'renders a caption' do
      html = render_grid(grid) do |g|
        g.caption 'All dummies'
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('<caption>All dummies</caption>')
    end
  end
end
