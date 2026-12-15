describe 'the core extensions of the gem' do
  describe Wice::WgHash do
    describe '.deep_clone' do
      it 'clones nested hashes' do
        original = { a: { b: 'c' } }

        clone = described_class.deep_clone(original)
        clone[:a][:b] = 'changed'

        expect(original[:a][:b]).to eq 'c'
      end

      it 'converts controller parameters into a hash' do
        parameters = ActionController::Parameters.new(a: { b: 'c' })

        expect(described_class.deep_clone(parameters)).to eq('a' => { 'b' => 'c' })
      end
    end

    describe '.add_or_append_class_value!' do
      it 'sets the class of a hash without one' do
        expect(described_class.add_or_append_class_value!({}, 'new')).to eq(class: 'new')
      end

      it 'appends to an existing class' do
        expect(described_class.add_or_append_class_value!({ class: 'old' }, 'new'))
          .to eq(class: 'old new')
      end

      it 'prepends to an existing class' do
        expect(described_class.add_or_append_class_value!({ class: 'old' }, 'new', true))
          .to eq(class: 'new old')
      end

      it 'takes over a class under a string key' do
        expect(described_class.add_or_append_class_value!({ 'class' => 'old' }, 'new'))
          .to eq(class: 'old new')
      end
    end

    describe '.make_hash' do
      it 'builds a one element hash' do
        expect(described_class.make_hash(:key, 'value')).to eq(key: 'value')
      end

      it 'builds nothing for a blank value' do
        expect(described_class.make_hash(:key, '')).to eq({})
      end
    end

    describe '.rec_merge' do
      it 'merges nested hashes' do
        expect(described_class.rec_merge({ a: { b: 1 } }, a: { c: 2 }))
          .to eq(a: { b: 1, c: 2 })
      end

      it 'overwrites a value that is not a hash' do
        expect(described_class.rec_merge({ a: 1 }, a: 2)).to eq(a: 2)
      end
    end

    describe '.parameter_names_and_values' do
      it 'turns a nested hash into parameter names' do
        expect(described_class.parameter_names_and_values('g' => { 'f' => { 'name' => 'x' } }))
          .to eq([['g[f][name]', 'x']])
      end
    end
  end

  describe Wice::WgEnumerable do
    it 'knows when all items are of a class' do
      expect(described_class.all_items_are_of_class(%w[a b], String)).to be true
    end

    it 'knows when one item is not' do
      expect(described_class.all_items_are_of_class(['a', 1], String)).to be false
    end

    it 'says no for an empty enumerable' do
      expect(described_class.all_items_are_of_class([], String)).to be false
    end
  end

  describe Wice::WgArray do
    it 'turns a list into a parameter name' do
      expect(described_class.to_parameter_name(%w[foo bar baz])).to eq 'foo[bar][baz]'
    end

    it 'takes a single element' do
      expect(described_class.to_parameter_name(['foo'])).to eq 'foo'
    end
  end

  describe 'Object#deep_send' do
    it 'sends a chain of messages' do
      dummy = Dummy.new(name: 'Alice')

      expect(dummy.deep_send(:name, :upcase)).to eq 'ALICE'
    end

    it 'returns nothing when a message is not understood' do
      expect(Dummy.new.deep_send(:name, :no_such_method)).to be_nil
    end
  end

  describe 'ActionView tag options' do
    it 'renders a hash of html options' do
      expect(view.public_tag_options(class: 'a')).to include('class="a"')
    end
  end
end
