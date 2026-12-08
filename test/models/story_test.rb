require "test_helper"

class StoryTest < ActiveSupport::TestCase
  test "похожие истории уважают область доступных записей" do
    source = stories(:published)
    other = stories(:anonymous)
    other.tags << tags(:salary)
    ability = Ability.new(nil)
    ability.cannot :show, Story, id: other.id

    assert_equal [ other ], Story.related_to(source).to_a
    assert_empty Story.accessible_by(ability, :show).related_to(source)
  end

  test "vote_stats считает проценты" do
    story = stories(:published)
    story.votes.create!(user: users(:anna), verdict: "normal")

    assert_equal({ "normal" => 50, "disputed" => 0, "abnormal" => 50 }, story.reload.vote_stats)
  end

  test "без голосов везде ноль" do
    assert_equal({ "normal" => 0, "disputed" => 0, "abnormal" => 0 }, stories(:pending).vote_stats)
  end

  test "votes_from_grade — голоса других людей того же грейда" do
    story = stories(:published)

    assert_equal [ votes(:boris_on_published) ], story.votes_from_grade(users(:anna))
    assert_empty story.votes_from_grade(users(:boris)), "свой голос не считается"
  end
end

class StoryFiltersTest < ActiveSupport::TestCase
  test "поиск по заголовку и тексту без учёта регистра, в том числе по-русски" do
    assert_equal [ stories(:published) ], Story.published.search("ПЕРЕРАБОТКИ").to_a
    assert_equal [ stories(:anonymous) ], Story.published.search("наличными").to_a
    assert_empty Story.published.search("отпуск")
  end

  test "фильтр по тегу и грейду, фильтры сочетаются" do
    assert_equal [ stories(:published) ], Story.published.with_tag(tags(:salary).id).to_a
    assert_equal [ stories(:anonymous) ], Story.published.with_grade("intern").to_a
    assert_equal [ stories(:published) ], Story.published.with_tag(tags(:salary).id).with_tag(tags(:design).id).with_grade("junior").to_a
    assert_empty Story.published.with_tag(tags(:salary).id).with_grade("intern")
  end

  test "сортировка: новые, старые, популярные" do
    stories(:anonymous).update_columns(created_at: 2.days.ago)
    stories(:published).update_columns(created_at: 1.day.ago)
    [ :anna, :vera ].each { |name| stories(:anonymous).votes.create!(user: users(name), verdict: "normal") }

    assert_equal [ stories(:published), stories(:anonymous) ], Story.published.sorted(nil).to_a
    assert_equal [ stories(:anonymous), stories(:published) ], Story.published.sorted("old").to_a
    assert_equal [ stories(:anonymous), stories(:published) ], Story.published.sorted("popular").to_a
  end

  test "votes_count растёт при голосе и уменьшается при отмене" do
    story = stories(:anonymous)
    vote = story.votes.create!(user: users(:anna), verdict: "normal")
    assert_equal 1, story.reload.votes_count

    vote.destroy
    assert_equal 0, story.reload.votes_count
  end

  test "в популярных сначала полезные ответы, несколько отметок ответа считаются один раз" do
    story = stories(:anonymous)
    story.update!(created_at: 2.days.ago)
    other_story = stories(:published)
    other_story.update!(created_at: 1.day.ago)
    story.votes.create!(user: users(:anna), verdict: :normal)
    story.votes.create!(user: users(:vera), verdict: :normal)
    comment = comments(:boris_on_published)
    [ users(:anna), users(:vera) ].each { |user| user.usefulnesses.create!(usefulable: comment) }

    assert_equal [ other_story, story ], Story.published.sorted("popular").to_a

    answer = story.comments.create!(body: "Полезный ответ", user: users(:vera))
    users(:anna).usefulnesses.create!(usefulable: answer)

    assert_equal [ story, other_story ], Story.published.sorted("popular").to_a
    assert_equal [ other_story, story ], Story.published.sorted("new").to_a
  end

  test "пустые и неверные значения фильтров ничего не ломают" do
    assert_equal Story.published.count, Story.published.with_tag("").with_grade("").search("").count
    assert_equal Story.published.count, Story.published.with_grade("boss").count
  end
end

class StoryValidationTest < ActiveSupport::TestCase
  test "заголовок и текст истории обязательны" do
    story = Story.new(user: users(:anna))
    assert_not story.valid?
    assert_includes story.errors[:title], "Напишите заголовок"
    assert_includes story.errors[:body], "Расскажите свою историю"
  end

  test "картинка не может быть текстом с расширением .png" do
    story = stories(:published)
    story.images = [ file_fixture("not_image.png").open ]

    assert_not story.valid?
    assert_includes story.errors[:images], "Картинки должны быть в формате PNG, JPG или WEBP, каждая не больше 5 МБ"
  end

  test "не больше четырёх картинок" do
    story = stories(:published)

    story.images = Array.new(5) { file_fixture("avatar.png").open }
    assert_not story.valid?
    assert_includes story.errors[:images], "Можно прикрепить не больше 4 картинок"

    story.images = Array.new(4) { file_fixture("avatar.png").open }
    assert story.valid?
  end
end
