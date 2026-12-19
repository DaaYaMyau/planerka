require "test_helper"

class UsefulnessTest < ActiveSupport::TestCase
  test "можно отметить чужой комментарий и статью независимо друг от друга" do
    user = users(:anna)
    comment = comments(:boris_on_published)
    article = articles(:overtime)
    first = user.usefulnesses.create!(usefulable: comment)
    second = user.usefulnesses.create!(usefulable: article)

    assert_includes comment.usefulnesses, first
    assert_includes article.usefulnesses, second
    assert_equal 0, user.topic_reputations.count
    assert_equal 0, user.paperclip_transactions.count
  end

  test "собственный комментарий отмечать нельзя" do
    mark = Usefulness.new(user: users(:boris), usefulable: comments(:boris_on_published))
    assert_not mark.valid?
    assert mark.errors[:usefulable].present?
  end

  test "повторную отметку запрещают модель и база" do
    attributes = { user: users(:anna), usefulable: comments(:boris_on_published) }
    Usefulness.create!(attributes)
    duplicate = Usefulness.new(attributes)
    assert_not duplicate.valid?
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save!(validate: false) }
  end

  test "материал и пользователь обязательны, другие типы недоступны" do
    assert_not Usefulness.new(user: users(:anna)).valid?
    assert_not Usefulness.new(usefulable: articles(:overtime)).valid?
    assert_not Usefulness.new(user: users(:anna), usefulable: stories(:published)).valid?
    assert_not Usefulness.new(user: users(:anna), usefulable_type: "Comment", usefulable_id: -1).valid?

    assert_raises(ActiveRecord::StatementInvalid) do
      Usefulness.new(user: users(:anna), usefulable: stories(:published)).save!(validate: false)
    end
    assert_raises(ActiveRecord::InvalidForeignKey) do
      Usefulness.new(user_id: -1, usefulable: articles(:overtime)).save!(validate: false)
    end
  end

  test "удаление комментария, статьи или пользователя удаляет связанные отметки" do
    [ comments(:boris_on_published), articles(:overtime) ].each do |material|
      mark = Usefulness.create!(user: users(:anna), usefulable: material)
      material.destroy!
      assert_not Usefulness.exists?(mark.id)
    end

    user = User.create!(email: "service@example.com", password: "testtest")
    mark = user.usefulnesses.create!(usefulable: articles(:trial))
    user.destroy!
    assert_not Usefulness.exists?(mark.id)
  end
end
