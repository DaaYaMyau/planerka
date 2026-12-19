require "test_helper"

class MerchTest < ActionDispatch::IntegrationTest
  test "переход из профиля открывает три раздела мерча" do
    sign_in users(:anna)

    get profile_path
    assert_select "a[href=?]", profile_merch_path, text: "Мерч"

    get profile_merch_path
    assert_response :success
    assert_select ".M_MerchPack", count: 4
    assert_select ".M_MerchPackTag", text: "3 предмета"
    assert_select "#merch-pack-title", "Есть мысль"
    assert_select ".M_MerchPackDetails button[disabled]", "Получить набор"

    get profile_merch_path(pack: "to-go")
    assert_response :success
    assert_select "#merch-pack-title", "С собой"
    assert_select ".C_MerchTabs a[aria-current=page][href=?]", profile_merch_path

    get profile_merch_agenda_path
    assert_response :success
    assert_select "h2", "Моя повестка"
    assert_select ".M_MerchTask", count: 4
  end

  test "в истории операций виден только баланс и журнал владельца" do
    user = users(:anna)
    user.paperclip_transactions.create!(amount: 5, reason: "comment_usefulness", source_key: "test-grant")
    user.paperclip_transactions.create!(amount: -5, reason: "comment_usefulness_reversal", source_key: "test-reversal")
    users(:boris).paperclip_transactions.create!(amount: 999, reason: "comment_usefulness", source_key: "other-user")
    sign_in user

    assert_no_difference "PaperclipTransaction.count" do
      get profile_merch_paperclips_path
      assert_response :success
      assert_select ".M_MerchBalance .M_MerchAmount", text: "0"
      assert_select ".M_MerchJournalEntry .M_MerchAmount", count: 2
      assert_select ".M_MerchJournalEntry .M_MerchAmount", text: "+999", count: 0
    end
  end

  test "раздел мерча доступен только из аккаунта с доступом к медиа" do
    [ profile_merch_path, profile_merch_agenda_path, profile_merch_paperclips_path ].each do |path|
      get path
      assert_redirected_to new_user_session_path
    end

    Rails.configuration.x.teaser = true
    sign_in users(:anna)
    get profile_merch_path
    assert_redirected_to root_path
  ensure
    Rails.configuration.x.teaser = false
  end
end
