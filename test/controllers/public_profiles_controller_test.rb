require "test_helper"

class PublicProfilesControllerTest < ActionDispatch::IntegrationTest
  test "из комментария можно открыть профиль с публичными данными" do
    comment = comments(:boris_on_published)
    profile = comment.user.profile
    profile.update!(bio: "Помогаю с первыми рабочими задачами.", profession: tags(:design))
    get story_path(comment.story)
    assert_select "#comment_#{comment.id} a[href=?]", public_profile_path(profile), text: profile.nickname

    get public_profile_path(profile)
    assert_response :success
    assert_select "h1", text: profile.nickname
    assert_includes response.body, profile.bio
    assert_includes response.body, profile.profession.name
    assert_not_includes response.body, comment.user.email
    assert_not_includes response.body, "Мой вклад"
  end

  test "комментарий под закрытой историей не открывает профиль посторонним" do
    user = users(:vera)
    stories(:pending).comments.create!(user: user, body: "Комментарий в истории на модерации")

    get public_profile_path(user.profile)
    assert_response :not_found
  end

  test "публичные показатели учитывают только опубликованные обсуждения" do
    comment = comments(:boris_on_published)
    contributor = comment.user
    [ users(:anna), users(:vera) ].each { |reader| reader.usefulnesses.create!(usefulable: comment) }
    hidden_topic = Tag.create!(name: "Закрытая тема", kind: :topic)
    hidden_story = stories(:pending)
    hidden_story.tags << hidden_topic
    hidden_comment = hidden_story.comments.create!(body: "Комментарий под закрытой историей", user: contributor)
    users(:anna).usefulnesses.create!(usefulable: hidden_comment)

    get public_profile_path(contributor.profile)
    assert_select ".M_ProfileMetric dd", text: "24", count: 1
    assert_select ".M_ProfileMetric dd", text: "1", count: 2
    assert_select ".M_ProfileTopic meter[value='24']", count: 1
    assert_not_includes response.body, hidden_topic.name
    assert_not_includes response.body, "Скрепки"
    assert_not_includes response.body, "Где вы можете помочь"
  end

  test "имя автора анонимной истории не становится ссылкой" do
    story = stories(:anonymous)
    get story_path(story)

    assert_select "#story_#{story.id} .M_StoryAuthor", text: /Анонимно/
    assert_select "#story_#{story.id} .M_StoryAuthor a", count: 0
  end
end
