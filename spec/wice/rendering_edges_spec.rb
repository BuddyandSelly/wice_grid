describe 'the edges of a rendered grid' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30)
    Dummy.create!(name: 'Bob', age: 30)
  end

  describe 'the csv export button' do
    it 'is rendered in the pagination panel' do
      html = render_grid(grid(enable_export_to_csv: true))

      expect(html).to include('export-to-csv-button')
    end

    it 'can be hidden' do
      html = render_grid(grid(enable_export_to_csv: true), hide_csv_button: true)

      expect(html).not_to include('export-to-csv-button')
    end

    it 'is rendered without a pagination panel as well' do
      html = render_grid(grid(enable_export_to_csv: true, per_page: 1),
                         allow_showing_all_records: false)

      expect(html).to include('export-to-csv-button')
    end
  end

  describe 'the html attributes of a cell' do
    it 'are taken from the block when the column has none' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', html: nil) { |dummy| [dummy.name, { class: 'only-from-block' }] }
      end

      expect(html).to include('only-from-block')
    end

    it 'ignore an empty class from the block' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', html: { class: 'from-column' }) do |dummy|
          [dummy.name, { 'class' => '' }]
        end
      end

      expect(html).to include('class="from-column"')
    end

    it 'take a class option without html options' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', class: 'from-class', html: nil) { |dummy| dummy.name }
      end

      expect(html).to include('from-class')
    end
  end

  describe 'the row attributes' do
    it 'are ignored when the block returns nothing' do
      html = render_grid(grid) do |g|
        g.row_attributes { |_dummy| nil }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('Alice')
    end

    it 'have to be a hash' do
      expect do
        render_grid(grid) do |g|
          g.row_attributes { |_dummy| 'not a hash' }
          g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
        end
      end.to raise_error(Wice::WiceGridArgumentError, /must return a hash/)
    end
  end

  describe 'cycling the row styles with the sorted column' do
    it 'keeps the style while the value of the ordered column repeats' do
      html = render_grid(grid(order: 'age'), sorting_dependant_row_cycling: true) do |g|
        g.column(name: 'Age', attribute: 'age') { |dummy| dummy.age }
      end

      expect(html.scan('class="odd"').size).to eq 2
    end

    it 'changes the style when the value changes' do
      Dummy.create!(name: 'Carol', age: 40)

      html = render_grid(grid(order: 'age'), sorting_dependant_row_cycling: true) do |g|
        g.column(name: 'Age', attribute: 'age') { |dummy| dummy.age }
      end

      expect(html).to include('class="even"')
    end
  end

  describe 'the rightmost column of the header' do
    it 'hosts the filter icons of the last column when it can' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
        g.column { |dummy| "row #{dummy.id}" }
      end

      expect(html).to include('filter_icons')
      expect(html.scan(/<th[ >]/).size).to eq 4
    end

    it 'is added when the last column cannot host them' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
        g.column(name: 'Age', attribute: 'age') { |dummy| dummy.age }
      end

      expect(html.scan(/<th[ >]/).size).to eq 6
    end
  end

  describe 'detached filters' do
    it 'refuses two filters with the same id' do
      expect do
        view.define_grid(grid) do |g|
          g.column(name: 'Name', attribute: 'name', detach_with_id: :same) { |dummy| dummy.name }
          g.column(name: 'Age', attribute: 'age', detach_with_id: :same) { |dummy| dummy.age }
        end
      end.to raise_error(Wice::WiceGridException, /is already used/)
    end
  end

  describe 'the datepickers' do
    it 'renders the year range from the configuration' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on') { |dummy| dummy.born_on }
      end

      expect(html).to include('data-date-year-range')
    end

    it 'leaves the year range out when it is not configured' do
      stub_const('Wice::Defaults::DATEPICKER_YEAR_RANGE', nil)

      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on') { |dummy| dummy.born_on }
      end

      expect(html).not_to include('data-date-year-range')
    end

    it 'renders the value of a bootstrap datepicker' do
      html = render_grid(grid(params: filter_params(born_on: { fr: '1990-01-02' }))) do |g|
        g.column(name: 'Born', attribute: 'born_on',
                 filter_type: :bootstrap_datepicker) { |dummy| dummy.born_on }
      end

      expect(html).to include('1990-01-02')
    end

    it 'does not check for the bootstrap datepicker outside of development' do
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('production'))

      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on',
                 filter_type: :bootstrap_datepicker) { |dummy| dummy.born_on }
      end

      expect(html).not_to include('check-for-datepicker')
    end
  end

  describe 'a datetime filter' do
    it 'parses the datetime it is given' do
      Dummy.update_all(seen_at: Time.utc(2020, 3, 4, 5, 6))

      names = grid_names(params: filter_params(seen_at: { fr: '2019-01-01', to: '2021-01-01' })) do |g|
        g.column(name: 'Seen', attribute: 'seen_at') { |dummy| dummy.name }
      end

      expect(names).to eq %w[Alice Bob]
    end

    it 'ignores an empty datetime' do
      names = grid_names(params: filter_params(seen_at: { fr: '' })) do |g|
        g.column(name: 'Seen', attribute: 'seen_at') { |dummy| dummy.name }
      end

      expect(names).to eq %w[Alice Bob]
    end

  end

  describe 'the saved queries panel' do
    it 'renders a query object without a description' do
      query = double('SavedQuery', id: 1, name: 'a query')
      store = double('QueryStore')
      allow(store).to receive(:list).with(anything, anything).and_return([query])
      allow(Wice).to receive(:get_query_store_model).and_return(store)

      expect(view.saved_queries_panel(grid)).to include('a query')
    end
  end
end
