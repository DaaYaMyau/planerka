require "test_helper"

class PaperclipTransactionTest < ActiveSupport::TestCase
  def attributes
    { user: users(:anna), amount: 1, reason: "Тестовая операция", source_key: "test:operation:1" }
  end

  test "журнал допускает начисления и списания без заданной формулы" do
    credit = PaperclipTransaction.create!(attributes)
    debit = PaperclipTransaction.create!(attributes.merge(amount: -1, source_key: "test:operation:1:reversal"))
    assert_equal 0, users(:anna).paperclip_transactions.sum(:amount)
    assert_includes users(:anna).paperclip_transactions, credit
    assert_includes users(:anna).paperclip_transactions, debit
  end

  test "обязательны пользователь, ненулевая целая сумма, причина и ключ" do
    [ nil, 0, 1.5, "текст" ].each do |amount|
      assert_not PaperclipTransaction.new(attributes.merge(amount: amount)).valid?
    end
    %i[user reason source_key].each do |field|
      assert_not PaperclipTransaction.new(attributes.merge(field => nil)).valid?
    end
  end

  test "одну операцию нельзя записать дважды для одного пользователя" do
    PaperclipTransaction.create!(attributes)
    duplicate = PaperclipTransaction.new(attributes.merge(amount: 2))
    assert_not duplicate.valid?
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save!(validate: false) }
    assert PaperclipTransaction.new(attributes.merge(user: users(:boris))).valid?
  end

  test "база защищает сумму, причину, ключ и ссылку на пользователя" do
    [ { amount: 0 }, { reason: " " }, { source_key: " " } ].each do |invalid|
      assert_raises(ActiveRecord::StatementInvalid) do
        PaperclipTransaction.new(attributes.merge(invalid)).save!(validate: false)
      end
    end
    assert_raises(ActiveRecord::InvalidForeignKey) do
      PaperclipTransaction.new(attributes.except(:user).merge(user_id: -1)).save!(validate: false)
    end
  end

  test "удаление пользователя удаляет его журнал" do
    user = User.create!(email: "service@example.com", password: "testtest")
    transaction = user.paperclip_transactions.create!(attributes.except(:user))
    user.destroy!
    assert_not PaperclipTransaction.exists?(transaction.id)
  end
end
