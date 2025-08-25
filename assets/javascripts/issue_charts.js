$(function () {
  $(document).on('change', '#chart_type_select, #tracker_select, #time_tracking_select, #group_by_select', function () {
    const $optionsContainer = $('#chart-options');
    if ($optionsContainer.length === 0) {
      console.warn('[Chart] Missing #chart-options container');
      return;
    }

    const updateUrl = $optionsContainer.data('update-url');
    if (typeof updateUrl !== 'string' || updateUrl.trim() === '') {
      console.warn('[Chart] Missing or invalid update URL');
      return;
    }

    const chartData = {
      chart: {
        chart_type:     $('#chart_type_select').val() || '',
        name:           $('#name_field').val() || '',
        is_public:      $('#public_checkbox').is(':checked'),
        tracker_ids:    $('#tracker_select').val() || [], // ✅ 多選陣列
        time:           $('#time_tracking_select').val() || '',
        range_integer:  $('#range_field').val() || '',
        range_type:     $('#date_range_type_select').val() || '',
        group_by_field: $('#group_by_select').val() || '',
        issue_status:   $('#issue_status_select').val() || ''
      }
    };

    $.ajax({
      url: updateUrl,
      type: 'POST',
      dataType: 'script',
      data: chartData,
      beforeSend: () => {
        console.log('[Chart] Updating chart options...');
        // Optional: show loading spinner
        // $optionsContainer.addClass('loading');
      },
      success: () => {
        console.log('[Chart] Chart options updated');
        // Optional: hide loading spinner
        // $optionsContainer.removeClass('loading');
      },
      error: (jqXHR, textStatus, errorThrown) => {
        console.error(`[Chart] AJAX Error: ${textStatus} - ${errorThrown}`);
        // Optional: show error message in UI
        // $optionsContainer.append(`<p class="error">${I18n.t('label_chart_error')}</p>`);
      }
    });
  });
});

document.addEventListener("DOMContentLoaded", function () {
  const exportButton = document.getElementById("export-png-button");
  exportButton?.addEventListener("click", function () {
    const canvas = document.querySelector("canvas");
    if (!canvas) {
      alert("⚠️ 找不到圖表畫布，無法匯出 PNG。請稍後再試。");
      return;
    }

    const link = document.createElement("a");
    link.download = "chart.png";
    link.href = canvas.toDataURL("image/png");
    link.click();
  });
});