<?php

// HTML helpers shared by the filter forms of the module's list pages (SDV Dashboard, SDV Plan change history).

namespace CCTC\SourceDataVerificationModule;

use CCTC\SourceDataVerificationModule\Classes\Dashboard;

// A filter dropdown that resets to the first page and submits its form on change
function filterSelect(string $name, array $options, string $current, string $anyLabel): string
{
    $html = "<select name='$name' class='x-form-text x-form-field' onchange='this.form.pg.value=0; this.form.submit()'>";
    $html .= "<option value=''>" . h($anyLabel) . "</option>";
    foreach ($options as $value => $label) {
        $sel = (string)$value === $current ? 'selected' : '';
        $html .= "<option value='" . h($value) . "' $sel>" . h($label) . "</option>";
    }
    return $html . '</select>';
}

function filterText(string $name, string $value, string $placeholder = ''): string
{
    return "<input type='text' name='$name' value='" . h($value) . "' placeholder='" . h($placeholder) . "' class='x-form-text x-form-field' style='width: 140px'>";
}

// $value is a filter bound such as '2026-12-15 00:00:00'; only the date part is shown
function filterDate(string $name, ?string $value): string
{
    return "<input type='date' name='$name' value='" . h($value ? substr($value, 0, 10) : '') . "' class='x-form-text x-form-field'>";
}

/**
 * Previous/next links, the "x to y of n" count, page size and order. Belongs inside the filter form, which must
 * have a hidden 'pg' input. $url builds a page link from query parameters; $keep holds the current filters.
 */
function pager(int $total, int $page, int $size, string $dir, callable $url, array $keep): string
{
    $pages = max(1, (int)ceil($total / $size));
    $from = $total === 0 ? 0 : $page * $size + 1;
    $to = min($total, ($page + 1) * $size);
    $prev = $page > 0 ? "<a class='btn btn-defaultrc btn-xs' id='cctc-sdv-prev' href='" . h($url(array_merge($keep, ['pg' => $page - 1]))) . "'><i class='fas fa-arrow-left'></i></a>" : '';
    $next = $page + 1 < $pages ? "<a class='btn btn-defaultrc btn-xs' id='cctc-sdv-next' href='" . h($url(array_merge($keep, ['pg' => $page + 1]))) . "'><i class='fas fa-arrow-right'></i></a>" : '';
    $sizes = '';
    foreach (Dashboard::PAGE_SIZES as $s) {
        $sel = $s === $size ? 'selected' : '';
        $sizes .= "<option $sel>$s</option>";
    }
    $dirSel = fn($d) => $d === $dir ? 'selected' : '';
    return "<div class='cctc-sdv-pager'>$prev $next <span id='cctc-sdv-paging'>$from to $to of $total</span>
            <label>Page size <select name='size' onchange='this.form.pg.value=0; this.form.submit()'>$sizes</select></label>
            <label>Order <select name='dir' onchange='this.form.submit()'><option value='desc' {$dirSel('desc')}>Newest first</option><option value='asc' {$dirSel('asc')}>Oldest first</option></select></label></div>";
}
