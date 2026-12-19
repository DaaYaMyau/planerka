require "test_helper"

class ArticleTest < ActiveSupport::TestCase
  test "заголовок статьи обязателен" do
    article = Article.new(slug: "novaya")
    assert_not article.valid?
    assert_includes article.errors[:title], "Напишите заголовок"
  end

  test "рекомендации считаются только среди доступных статей" do
    available = articles(:overtime)
    unavailable = articles(:trial)
    available.tags << tags(:salary)
    unavailable.tags << tags(:salary)
    ability = Ability.new(nil)
    ability.cannot :read, Article, id: unavailable.id
    assert_equal [ available ], Article.accessible_by(ability, :read).recommended_for(stories(:published)).to_a
  end

  test "счётчик просмотров по умолчанию нулевой и принимает только неотрицательные целые" do
    article = articles(:overtime)
    assert_equal 0, article.views_count
    [ nil, -1, 1.5 ].each do |count|
      article.views_count = count
      assert_not article.valid?
    end
    assert_raises(ActiveRecord::StatementInvalid) { article.update_columns(views_count: -1) }
    assert_raises(ActiveRecord::NotNullViolation) { article.update_columns(views_count: nil) }
    assert article.update(views_count: 1)
  end
end
