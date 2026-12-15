Gem::Specification.new do |s|
  s.name          = 'wice_grid'
  s.version       = '3.6.3'
  s.authors       = ['Yuri Leikind and contributors']
  s.email         = ['yuri.leikind@gmail.com']
  s.homepage      = 'https://github.com/leikind/wice_grid'
  s.summary       = 'A Rails grid plugin to quickly create grids with sorting, pagination, and filters.'
  s.description   = 'A Rails grid plugin to create grids with sorting, pagination, and filters generated automatically based on column types. ' \
    'The contents of the cell are up for the developer, just like one does when rendering a collection via a simple table. ' \
    'WiceGrid automates implementation of filters, ordering, paginations, CSV export, and so on. ' \
    'Ruby blocks provide an elegant means for this.'

  s.files         = `git ls-files`.split($INPUT_RECORD_SEPARATOR)
  s.license       = 'MIT'
  s.require_paths = ['lib']
  s.date          = '2016-06-15'

  s.required_ruby_version = '>= 3.2'

  s.add_dependency 'actionpack',        ['>= 7.0']
  s.add_dependency 'activerecord',      ['>= 7.0']
  s.add_dependency 'coffee-rails',      ['>= 5.0']
  # csv is not a default gem since Ruby 3.4, and the CSV export needs it
  s.add_dependency 'csv',               ['>= 3.0']
  s.add_dependency 'kaminari',          ['~> 1.2']
  s.add_dependency 'railties',          ['>= 7.0']

  s.add_development_dependency('bundler',   '>= 2.4')
  s.add_development_dependency('rake',      '~> 13.0')
  s.add_development_dependency('rspec',     '~> 3.13')
  s.add_development_dependency('rubocop',   '~> 1.90')
  s.add_development_dependency('simplecov', '~> 1.1')
  s.add_development_dependency('sqlite3',   '~> 2.0')
  s.add_development_dependency('yard',      '~> 0.9')
end
