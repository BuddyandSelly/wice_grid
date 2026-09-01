describe 'rendering a grid' do
  it 'renders a table with a header and the rows of the resultset' do
    html = render_grid

    expect(html).to include('<table')
    expect(html).to include('Name')
    expect(html).to include('test')
  end

  describe 'arguments' do
    it 'requires a block' do
      expect { view.grid(grid) }
        .to raise_error(Wice::WiceGridArgumentError, /Missing block for the grid helper/)
    end

    it 'requires a WiceGrid' do
      expect { render_grid(Dummy.all) }
        .to raise_error(Wice::WiceGridArgumentError, /must be an instance of the WiceGrid class/)
    end

    it 'rejects unknown options' do
      expect { render_grid(grid, no_such_option: true) }.to raise_error(ArgumentError)
    end
  end

  describe 'the filter row' do
    it 'is rendered by default' do
      expect(render_grid).to include('wg-filter-row')
    end

    it 'is not rendered with show_filters: false' do
      expect(render_grid(grid, show_filters: false)).not_to include('wg-filter-row')
    end

    it 'is always rendered with show_filters: true' do
      expect(render_grid(grid, show_filters: true)).to include('wg-filter-row')
    end

    it 'can hide the submit button' do
      html = render_grid(grid, hide_submit_button: true)

      expect(html).not_to include('_submit_grid_icon')
    end

    it 'can hide the reset button' do
      html = render_grid(grid, hide_reset_button: true)

      expect(html).not_to include('_reset_grid_icon')
    end

    it 'has no input for a column without a filter' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', filter: false) { |dummy| dummy.name }
      end

      expect(html).not_to include('g[f][name]')
    end
  end

  describe 'the pagination panel' do
    it 'is rendered below the table' do
      expect(render_grid).to include('pagination')
    end

    it 'can be rendered above the table as well' do
      Dummy.create!(name: 'second')
      html = render_grid(grid(per_page: 1), upper_pagination_panel: true)

      expect(html.scan('pagination_status').size).to eq 2
    end
  end

  describe 'html options' do
    it 'passes html options to the table tag' do
      html = render_grid(grid, html: { class: 'my-grid', id: 'my_id' })

      expect(html).to include('my-grid')
      expect(html).to include('id="my_id"')
    end

    it 'passes html options to the header row' do
      html = render_grid(grid, header_tr_html: { class: 'my-header' })

      expect(html).to include('my-header')
    end

    it 'takes a class for the table' do
      expect(render_grid(grid, class: 'from-class-option')).to include('from-class-option')
    end
  end

  describe 'row cycling' do
    before { Dummy.create!(name: 'second') }

    it 'alternates odd and even rows' do
      html = render_grid

      expect(html).to include('odd')
      expect(html).to include('even')
    end

    it 'can cycle depending on the sorted column' do
      html = render_grid(grid, sorting_dependant_row_cycling: true)

      expect(html).to include('<tr')
    end
  end

  describe 'a blank slate' do
    let(:empty_grid) { grid(relation: Dummy.where(name: 'nothing matches')) }

    it 'replaces the grid with a block' do
      html = view.grid(empty_grid) do |g|
        g.blank_slate { 'no records' }
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end.to_s

      expect(html).to include('no records')
      expect(html).not_to include('<table')
    end

    it 'replaces the grid with a string' do
      html = view.grid(empty_grid) do |g|
        g.blank_slate 'nothing here'
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end.to_s

      expect(html).to include('nothing here')
    end

    it 'rejects anything else' do
      expect do
        view.grid(empty_grid) { |g| g.blank_slate(1) }
      end.to raise_error(Wice::WiceGridArgumentError, /blank_slate accepts only/)
    end
  end

  describe 'columns' do
    it 'renders a column without a name and without an attribute' do
      html = render_grid(grid) { |g| g.column { |dummy| "row #{dummy.id}" } }

      expect(html).to include('row 1')
    end

    it 'renders html options of a column' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', html: { class: 'cell-class' }) { |dummy| dummy.name }
      end

      expect(html).to include('cell-class')
    end

    it 'can leave a column out of the html' do
      html = render_grid(grid) do |g|
        g.column(name: 'Hidden', attribute: 'name', in_html: false) { |dummy| dummy.name }
        g.column(name: 'Shown', attribute: 'age') { |dummy| dummy.age }
      end

      expect(html).to include('Shown')
      expect(html).not_to include('Hidden')
    end

    it 'can turn ordering off' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', ordering: false) { |dummy| dummy.name }
      end

      expect(html).not_to include('order=')
    end

    it 'links the header of an ordered column' do
      html = render_grid

      expect(html).to include('g%5Border%5D=name&amp;g%5Border_direction%5D=asc')
    end
  end
end
