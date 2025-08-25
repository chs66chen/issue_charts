$(function () {
  const $form = $('#chart-edit-form');
  const $optionsContainer = $('#chart-options');

  if ($form.length === 0 || $optionsContainer.length === 0) {
    console.warn("Missing form or chart-options container");
    return;
  }

  $form.on('submit', function (e) {
    const name = $('#name_field').val().trim();
    if (!name) {
      e.preventDefault();
      alert("請輸入圖表名稱");
      return;
    }

    // 顯示 loading 狀態
    $optionsContainer.addClass("loading");
    $form.find('input[type=submit]').prop('disabled', true);

    // 可選：延遲解除 loading（若非 AJAX 提交）
    setTimeout(function () {
      $optionsContainer.removeClass("loading");
      $form.find('input[type=submit]').prop('disabled', false);
    }, 3000); // 可依實際情況調整
  });
});