require "test_helper"

class TopicReputationTest < ActiveSupport::TestCase
  test "репутация связывает пользователя и тему, начальное значение нулевое" do
    reputation = users(:anna).topic_reputations.create!(tag: tags(:salary))
    assert_equal 0, reputation.score
    assert_includes tags(:salary).topic_reputations, reputation
  end

  test "обязательны пользователь, тематический тег и целое значение" do
    assert_not TopicReputation.new(tag: tags(:salary)).valid?
    assert_not TopicReputation.new(user: users(:anna)).valid?
    %i[design trial].each do |tag|
      assert_not TopicReputation.new(user: users(:anna), tag: tags(tag)).valid?
    end
    [ nil, 1.5, "текст" ].each do |score|
      assert_not TopicReputation.new(user: users(:anna), tag: tags(:salary), score: score).valid?
    end
  end

  test "повторную пару запрещают модель и база" do
    attributes = { user: users(:anna), tag: tags(:salary) }
    TopicReputation.create!(attributes)
    duplicate = TopicReputation.new(attributes)
    assert_not duplicate.valid?
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save!(validate: false) }
    assert_raises(ActiveRecord::InvalidForeignKey) do
      TopicReputation.new(user_id: -1, tag: tags(:salary)).save!(validate: false)
    end
  end

  test "тип темы с репутацией нельзя изменить, название можно" do
    TopicReputation.create!(user: users(:anna), tag: tags(:salary))
    tag = tags(:salary)
    assert tag.update(name: "оплата труда")
    assert_not tag.update(kind: :profession)
    assert tag.errors[:kind].present?
  end

  test "удаление пользователя или тега удаляет его репутацию" do
    first = users(:anna).topic_reputations.create!(tag: tags(:salary))
    user = User.create!(email: "service@example.com", password: "testtest")
    second = user.topic_reputations.create!(tag: tags(:salary))
    user.destroy!
    assert_not TopicReputation.exists?(second.id)
    tags(:salary).destroy!
    assert_not TopicReputation.exists?(first.id)
  end
end
