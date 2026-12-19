require "test_helper"

module Admin
  class EditorialAnalyticsControllerTest < ActionDispatch::IntegrationTest
    test "редактор может найти темы без полезных ответов" do
      without_answers = Tag.create!(name: "Ответов пока нет", kind: :topic)
      stories(:anonymous).tags << without_answers
      users(:anna).usefulnesses.create!(usefulable: comments(:boris_on_published))
      sign_in users(:admin)

      get admin_editorial_analytics_url(topic_sort: "needs_answers")
      assert_select "section[aria-labelledby='editorial-topics'] tbody tr", count: 2 do |rows|
        assert_equal [ without_answers.name, tags(:salary).name ], rows.map { |row| row.at_css("th").text }
      end
    end

    test "редакционная сводка доступна только администратору" do
      get admin_editorial_analytics_url
      assert_redirected_to new_user_session_url

      sign_in users(:boris)
      get admin_editorial_analytics_url
      assert_redirected_to root_url
      get profile_url
      assert_select "a[href=?]", admin_editorial_analytics_path, count: 0

      sign_in users(:admin)
      get profile_url
      assert_select "a[href=?]", admin_editorial_analytics_path, text: "Редакционная аналитика"
      get admin_editorial_analytics_url
      assert_response :success
    end

    test "сводка показывает отдельные метрики и не раскрывает участников" do
      published = stories(:anonymous)
      published.tags << tags(:salary)
      stories(:pending).tags << tags(:salary)
      draft_only_topic = Tag.create!(name: "Тема на модерации", kind: :topic)
      stories(:pending).tags << draft_only_topic
      comment = published.comments.create!(body: "Личный текст комментария", user: users(:boris))
      [ users(:anna), users(:vera) ].each { |user| user.usefulnesses.create!(usefulable: comment) }
      pending_comment = stories(:pending).comments.create!(body: "Ответ на модерации", user: users(:boris))
      users(:anna).usefulnesses.create!(usefulable: pending_comment)

      article = articles(:overtime)
      users(:anna).usefulnesses.create!(usefulable: article)
      2.times { get article_url(article) }
      sign_in users(:admin)
      get admin_editorial_analytics_url

      assert_response :success
      assert_select "section[aria-labelledby='editorial-topics'] tbody tr", count: 1 do |rows|
        assert_equal %w[зарплата 2 1], rows.first.css("th, td").map { |cell| cell.text.strip }
      end
      assert_select "section[aria-labelledby='editorial-articles'] tbody tr", count: 2 do |rows|
        assert_equal [ article.title, "2", "1" ], rows.first.css("th, td").map { |cell| cell.text.strip }
      end
      assert_not_includes response.body, profiles(:boris).nickname
      assert_not_includes response.body, users(:vera).email
      assert_not_includes response.body, comment.body
    end
  end
end
