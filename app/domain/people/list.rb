module People
  # Application service: one page of users, ordered by the repository.
  class List
    DEFAULT_PER_PAGE = 25
    MAX_PER_PAGE = 100

    Page = Data.define(:items, :page, :per_page, :total)

    def initialize(repository:)
      @repository = repository
    end

    # Bad pagination values fall back to defaults.
    def call(page: nil, per_page: nil)
      page = positive_int(page) || 1
      per_page = [ positive_int(per_page) || DEFAULT_PER_PAGE, MAX_PER_PAGE ].min

      items = @repository.list(limit: per_page, offset: (page - 1) * per_page)
      Shared::Result.success(Page.new(items:, page:, per_page:, total: @repository.count))
    end

    private

    def positive_int(value)
      int = Integer(value, exception: false)
      int if int&.positive?
    end
  end
end
