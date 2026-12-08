require "test_helper"

class ServiceWorkflowTest < ActionDispatch::IntegrationTest
  test "польза комментария меняет профиль, рекомендации и ленту, отмена возвращает их обратно" do
    story = stories(:published)
    comment = comments(:boris_on_published)
    reader = users(:anna)
    author = users(:boris)
    other_story = users(:vera).stories.create!(title: "Вопрос о зарплате", body: "Текст", status: :published,
                                              tags: [ tags(:salary) ], created_at: 1.hour.ago, votes_count: 10)

    sign_in reader
    mark_path = story_comment_usefulness_path(story, comment)
    get story_url(story)
    assert_select "form[action=?] button", mark_path, text: "Полезно", count: 1
    post mark_path

    get root_url(sort: "popular")
    assert_operator response.body.index(story.title), :<, response.body.index(other_story.title)
    sign_out reader

    sign_in author
    get profile_url
    assert_select "section[aria-labelledby='profile-contribution-heading'] strong", text: "5"
    assert_select "section[aria-labelledby='stories-to-help-heading'] a[href=?]", story_path(other_story), count: 1
    sign_out author

    sign_in reader
    delete mark_path
    get root_url(sort: "popular")
    assert_operator response.body.index(other_story.title), :<, response.body.index(story.title)
    sign_out reader

    sign_in author
    get profile_url
    assert_select "section[aria-labelledby='profile-contribution-heading'] strong", text: "0"
    assert_select "section[aria-labelledby='stories-to-help-heading'] a", count: 0
    assert_select "section[aria-labelledby='stories-to-help-heading'] p", text: /когда у вас будет тематическая репутация/
  end
end
