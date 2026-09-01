ActiveRecord::Base.establish_connection adapter: 'sqlite3', database: ':memory:'
ActiveRecord::Base.logger = Logger.new(File::NULL)
ActiveRecord::Schema.verbose = false

load File.expand_path('../schema.rb', __dir__)

class Group < ActiveRecord::Base
  has_many :dummies
end

class Dummy < ActiveRecord::Base
  belongs_to :group, optional: true
end

Dummy.create!(name: 'test')
