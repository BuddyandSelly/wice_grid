describe 'the details of a rendered grid' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30)
  end

  describe 'the filter row' do
    it 'is hidden until the grid is filtered' do
      html = render_grid(grid, show_filters: :when_filtered)

      expect(html).to include('style="display:none"')
    end

    it 'offers to hide the filters when they are shown' do
      html = render_grid(grid, show_filters: :when_filtered)

      expect(html).to include('wg-show-filter')
    end

    it 'has no rightmost column when no column has a filter' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name') { |dummy| dummy.name }
      end

      expect(html).not_to include('filter_icons')
    end

    it 'detaches nothing for a column without a filter' do
      instance = grid
      view.define_grid(instance) do |g|
        g.column(name: 'Name', attribute: 'name', filter: false,
                 detach_with_id: :name_filter) { |dummy| dummy.name }
        g.column(name: 'Age', attribute: 'age', detach_with_id: :age_filter) { |dummy| dummy.age }
      end

      expect(view.grid_filter(instance, :age_filter)).to include('name="g[f][age][eq]"')
      expect { view.grid_filter(instance, :name_filter) }
        .to raise_error(Wice::WiceGridException, /No filter with Detached ID/)
    end
  end

  describe 'the header of an ordered column' do
    it 'points to the opposite direction of an unusual order direction' do
      instance = grid(params: { g: { order: 'name', order_direction: 'sideways' } })

      expect(render_grid(instance)).to include('g%5Border_direction%5D=')
    end
  end

  describe 'the table tag' do
    it 'ignores a configuration that is not a list of classes' do
      stub_const('Wice::Defaults::DEFAULT_TABLE_CLASSES', 'not-a-list')

      html = render_grid

      expect(html).to include('class="wice-grid"')
      expect(html).not_to include('not-a-list')
    end
  end

  describe 'the title of the grid' do
    it 'says that the grid is filtered' do
      html = render_grid(grid(params: filter_params(name: 'Ali'))) do |g|
        g.caption 'Dummies'
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('<caption>Dummies</caption>')
    end
  end

  describe 'the javascript data of the grid' do
    it 'contains the column that has the focus' do
      html = render_grid(grid(params: { g: { foc: 'g_f_name' } }))

      expect(html).to include('data-foc="g_f_name"')
    end

    it 'does not check for the datepicker outside of development' do
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('production'))

      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on') { |dummy| dummy.born_on }
      end

      expect(html).not_to include('check-for-datepicker')
    end
  end

  describe 'a blank slate' do
    it 'renders a partial' do
      empty = grid(relation: Dummy.where(name: 'nothing'))

      html = view.grid(empty) do |g|
        g.blank_slate partial: 'blank_slate'
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end.to_s

      expect(html).to include('blank-slate-partial')
    end
  end

  describe 'the pagination panel' do
    it 'shows no pagination for an empty grid' do
      html = render_grid(grid(relation: Dummy.where(name: 'nothing')))

      expect(html).to include('0')
    end

    it 'offers to show all records' do
      Dummy.create!(name: 'Bob')

      html = render_grid(grid(per_page: 1))

      expect(html).to include('wg-show-all-link')
    end

    it 'warns before showing very many of them' do
      Dummy.create!(name: 'Bob')
      stub_const('Wice::Defaults::START_SHOWING_WARNING_FROM', 0)

      html = render_grid(grid(per_page: 1))

      expect(html).to include('data-confim-message')
    end

    it 'does not warn below the threshold' do
      Dummy.create!(name: 'Bob')
      stub_const('Wice::Defaults::START_SHOWING_WARNING_FROM', 100)

      html = render_grid(grid(per_page: 1))

      expect(html).not_to include('data-confim-message')
    end

    it 'does not offer it above the allowed limit' do
      Dummy.create!(name: 'Bob')
      stub_const('Wice::Defaults::SHOW_ALL_ALLOWED_UP_TO', 1)

      html = render_grid(grid(per_page: 1))

      expect(html).not_to include('wg-show-all-link')
    end

    it 'offers to go back to pagination in the show all mode' do
      Dummy.create!(name: 'Bob')

      html = render_grid(grid(per_page: 1, params: { g: { pp: '2' } }))

      expect(html).to include('wg-back-to-pagination-link')
    end

    it 'can be told not to offer showing all records' do
      Dummy.create!(name: 'Bob')

      html = render_grid(grid(per_page: 1), allow_showing_all_records: false)

      expect(html).not_to include('wg-show-all-link')
    end
  end

  describe 'the csv export' do
    it 'takes the html attributes out of a cell block that returns an array' do
      instance = grid(params: { g: { export: 'csv' } }, enable_export_to_csv: true)
      view.define_grid(instance) do |g|
        g.column(name: 'Name') { |dummy| [dummy.name, { class: 'ignored-in-csv' }] }
      end
      instance.csv_tempfile.close

      expect(File.read(instance.csv_tempfile.path)).to include('Alice')
    end
  end

  describe 'the cell of a column' do
    it 'takes html attributes from the column and the block' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', html: { class: 'from-column' }) do |dummy|
          [dummy.name, { 'class' => 'from-block' }]
        end
      end

      expect(html).to include('from-column from-block')
    end
  end
end
