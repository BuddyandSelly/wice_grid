describe 'declaring the columns of a grid' do
  before do
    Dummy.delete_all
    @group = Group.create!(name: 'Reds')
    Dummy.create!(name: 'Alice', age: 30, active: true, rating: 1.5,
                  price: 10.5, born_on: Date.new(1990, 1, 2), group: @group)
    Dummy.create!(name: 'Bob', age: 40, active: false, rating: 2.5,
                  price: 20.5, born_on: Date.new(1980, 6, 7))
  end

  describe 'the block of a column' do
    it 'renders whatever the block returns' do
      html = render_grid(grid) { |g| g.column(name: 'Upcased') { |dummy| dummy.name.upcase } }

      expect(html).to include('ALICE')
    end

    it 'can be left out when an attribute is given' do
      html = render_grid(grid) { |g| g.column(name: 'Name', attribute: 'name') }

      expect(html).to include('Alice')
    end

    it 'is required when there is no attribute' do
      expect { render_grid(grid) { |g| g.column(name: 'No attribute') } }
        .to raise_error(Wice::WiceGridArgumentError, /Missing column block without attribute/)
    end

    it 'can return html attributes for the cell together with the content' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name') { |dummy| [dummy.name, { class: 'from-the-block' }] }
      end

      expect(html).to include('from-the-block')
    end
  end

  describe 'the attribute of a column' do
    it 'must not contain a table name' do
      expect { render_grid(grid) { |g| g.column(name: 'Name', attribute: 'dummies.name') } }
        .to raise_error(Wice::WiceGridArgumentError, /must not contain a table name/)
    end

    it 'rejects a model without an attribute' do
      expect { render_grid(grid) { |g| g.column(name: 'Name', model: Group) } }
        .to raise_error(Wice::WiceGridArgumentError, /please use assoc: :name_of_association/)
    end
  end

  describe 'a column of an association' do
    def render_assoc_column(assoc)
      render_grid(grid(include: :group)) do |g|
        g.column(name: 'Group', attribute: 'name', assoc: assoc) { |dummy| dummy.group&.name }
      end
    end

    it 'takes the attribute from the associated model' do
      expect(render_assoc_column(:group)).to include('Reds')
    end

    it 'accepts an array of associations' do
      expect(render_assoc_column([:group])).to include('Reds')
    end

    it 'rejects anything but symbols' do
      expect { render_assoc_column('group') }
        .to raise_error(Wice::WiceGridArgumentError, /can only be a symbol or an array of symbols/)
    end

    it 'rejects an unknown association' do
      expect { render_assoc_column(:nonexistent) }
        .to raise_error(Wice::WiceGridArgumentError, /Association nonexistent not found/)
    end

    it 'needs an attribute' do
      expect do
        render_grid(grid) { |g| g.column(name: 'Group', assoc: :group) { |d| d.id } }
      end.to raise_error(Wice::WiceGridArgumentError, /:assoc is only used together with :attribute/)
    end
  end

  describe 'a custom filter' do
    def render_custom_filter(custom_filter)
      render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: custom_filter) { |dummy| dummy.name }
      end
    end

    it 'takes the values from the column with :auto' do
      html = render_custom_filter(:auto)

      expect(html).to include('<option value="Alice">')
      expect(html).to include('<option value="Bob">')
    end

    it 'takes an array of values' do
      expect(render_custom_filter(%w[one two])).to include('<option value="one">')
    end

    it 'takes an array of numbers' do
      expect(render_custom_filter([1, 2])).to include('<option value="1">')
    end

    it 'takes a hash of labels and values' do
      html = render_custom_filter('Label' => 'value')

      expect(html).to include('<option value="value">Label</option>')
    end

    it 'takes an array of label and value pairs' do
      html = render_custom_filter([['Label', 'value']])

      expect(html).to include('<option value="value">Label</option>')
    end

    it 'takes an empty array' do
      expect(render_custom_filter([])).to include('custom-dropdown')
    end

    it 'takes a symbol as a method to collect the values with' do
      expect(render_custom_filter(:name)).to include('<option value="Alice">')
    end

    it 'takes an array of symbols' do
      expect(render_custom_filter([:name])).to include('<option value="Alice">')
    end

    it 'rejects a mixed array' do
      expect { render_custom_filter([1, :two]) }
        .to raise_error(Wice::WiceGridArgumentError, /:custom_filter can equal/)
    end

    it 'rejects anything else' do
      expect { render_custom_filter(1) }
        .to raise_error(Wice::WiceGridArgumentError, /:custom_filter can equal/)
    end

    it 'labels the empty option' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: :auto,
                 filter_all_label: 'anything') { |dummy| dummy.name }
      end

      expect(html).to include('>anything</option>')
    end

    it 'can select multiple values' do
      html = render_grid(grid(params: filter_params(name: %w[Alice Bob]))) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: :auto,
                 allow_multiple_selection: true) { |dummy| dummy.name }
      end

      expect(html).to include('multiple="multiple"')
    end

    it 'filters by the selected value' do
      names = grid_names(params: filter_params(name: ['Alice'])) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: :auto) { |dummy| dummy.name }
      end

      expect(names).to eq %w[Alice]
    end
  end

  describe 'the filter type' do
    it 'can be given explicitly' do
      html = render_grid(grid) do |g|
        g.column(name: 'Age', attribute: 'age', filter_type: :string) { |dummy| dummy.age }
      end

      expect(html).to include('name="g[f][age]"')
    end

    it 'renders a range filter' do
      html = render_grid(grid) do |g|
        g.column(name: 'Age', attribute: 'age', filter_type: :range) { |dummy| dummy.age }
      end

      expect(html).to include('name="g[f][age][fr]"')
      expect(html).to include('name="g[f][age][to]"')
    end

    it 'filters by a range' do
      names = grid_names(params: filter_params(age: { fr: '35', to: '45' })) do |g|
        g.column(name: 'Age', attribute: 'age', filter_type: :range) { |dummy| dummy.age }
      end

      expect(names).to eq %w[Bob]
    end

    it 'renders a bootstrap datepicker' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on',
                 filter_type: :bootstrap_datepicker) { |dummy| dummy.born_on }
      end

      expect(html).to include('bootstrap-datepicker')
    end

    it 'renders an html5 datepicker' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on',
                 filter_type: :html5_datepicker) { |dummy| dummy.born_on }
      end

      expect(html).to include('type="date"')
    end

    it 'renders the rails date helper' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on',
                 filter_type: :rails_date_helper) { |dummy| dummy.born_on }
      end

      expect(html).to include('g[f][born_on][fr][')
    end
  end

  describe 'a boolean filter' do
    it 'labels the two options' do
      html = render_grid(grid) do |g|
        g.column(name: 'Active', attribute: 'active',
                 boolean_filter_true_label: 'on', boolean_filter_false_label: 'off') { |dummy| dummy.active }
      end

      expect(html).to include('>on</option>')
      expect(html).to include('>off</option>')
    end
  end

  describe 'the row handlers' do
    it 'adds html attributes to a row' do
      html = render_grid(grid) do |g|
        g.row_attributes { |dummy| { class: "row-#{dummy.name.downcase}" } }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('row-alice')
    end

    it 'adds a row before each row' do
      html = render_grid(grid) do |g|
        g.before_row { |dummy| "<tr><td>before #{dummy.name}</td></tr>" }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('before Alice')
    end

    it 'adds a row after each row' do
      html = render_grid(grid) do |g|
        g.after_row { |dummy| "<tr><td>after #{dummy.name}</td></tr>" }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('after Alice')
    end

    it 'skips a handler that returns nothing' do
      html = render_grid(grid) do |g|
        g.before_row { |_dummy| nil }
        g.after_row { |_dummy| false }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('Alice')
    end

    it 'replaces a row' do
      html = render_grid(grid) do |g|
        g.replace_row { |dummy| "<td colspan='2'>instead of #{dummy.name}</td>" }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('instead of Alice')
    end

    it 'adds a row after all rows' do
      html = render_grid(grid) do |g|
        g.last_row { '<tr><td>the last row</td></tr>' }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('the last row')
    end
  end
end
