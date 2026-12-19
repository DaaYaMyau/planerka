class EditorialAnalytics
  def self.topics(needs_answers: false)
    rows = Tag.topic
      .left_joins(story_tags: { story: { comments: :usefulnesses } })
      .where(story_tags: { story_id: Story.published.select(:id) })
      .select("tags.*", "COUNT(DISTINCT story_tags.story_id) AS published_stories_count",
              "COUNT(DISTINCT CASE WHEN usefulnesses.id IS NOT NULL THEN comments.id END) AS useful_answers_count")
      .group(:id)
    order = if needs_answers
      { useful_answers_count: :asc, published_stories_count: :desc }
    else
      { published_stories_count: :desc, useful_answers_count: :desc }
    end
    rows.order(order, name: :asc, id: :asc)
  end

  def self.articles
    Article.left_joins(:usefulnesses)
      .select("articles.*", "COUNT(usefulnesses.id) AS usefulness_count")
      .group(:id).order(usefulness_count: :desc, views_count: :desc, title: :asc, id: :asc)
  end
end
