<?php

defined('ABSPATH') || exit;

const BIKE_WORKSHOP_SEASONAL_SLUG = 'seasonal-tune-up';
const BIKE_WORKSHOP_CONTACT_SLUG  = 'bw-contact';

function bike_workshop_contact_pattern_id(): int
{
    static $pattern_id = null;

    if (null === $pattern_id) {
        $ids = get_posts([
            'post_type'      => 'wp_block',
            'name'           => BIKE_WORKSHOP_CONTACT_SLUG,
            'post_status'    => 'publish',
            'posts_per_page' => 1,
            'fields'         => 'ids',
            'orderby'        => 'ID',
            'order'          => 'ASC',
        ]);

        $pattern_id = (int) ($ids[0] ?? 0);
    }

    return $pattern_id;
}

function bike_workshop_tel_href(string $text): ?string
{
    $number = str_replace([' ', "\u{00A0}", '-', '.', '(', ')'], '', $text);

    return 1 === preg_match('/^\+[1-9][0-9]{6,14}\z/', $number) ? 'tel:' . $number : null;
}

// Editors change link text and URL separately, so the URL follows the visible number and a stale one never dials.
function bike_workshop_derive_tel_links(string $block_content, array $parsed_block): string
{
    $pattern_id = bike_workshop_contact_pattern_id();

    if (0 === $pattern_id || $pattern_id !== (int) ($parsed_block['attrs']['ref'] ?? 0)) {
        return $block_content;
    }

    $html = new WP_HTML_Tag_Processor($block_content);

    while ($html->next_tag('A')) {
        $href = $html->get_attribute('href');

        if (! is_string($href) || 0 !== stripos($href, 'tel:')) {
            continue;
        }

        $html->set_bookmark('tel');
        $text = '';

        while ($html->next_token() && ! ('A' === $html->get_tag() && $html->is_tag_closer())) {
            if ('#text' === $html->get_token_type()) {
                $text .= $html->get_modifiable_text();
            }
        }

        $html->seek('tel');
        $html->release_bookmark('tel');
        $tel = bike_workshop_tel_href($text);

        if (null === $tel) {
            $html->remove_attribute('href');
        } else {
            $html->set_attribute('href', $tel);
        }
    }

    return $html->get_updated_html();
}

add_filter('render_block_core/block', 'bike_workshop_derive_tel_links', 10, 2);

add_action(
    'init',
    static function (): void {
        $pattern_id = bike_workshop_contact_pattern_id();

        if (0 === $pattern_id) {
            return;
        }

        // Theme files cannot know a per-site post ID, so the footer and the Contact seed reference this slug instead.
        register_block_pattern('bike-workshop/contact', [
            'title'    => __('Workshop contact', 'bike-workshop'),
            'inserter' => false,
            'content'  => '<!-- wp:block {"ref":' . $pattern_id . '} /-->',
        ]);
    },
);

add_action(
    'acf/include_fields',
    static function (): void {
        // post_status "any" leaves out trash and auto-draft, so a trashed page gets no fields.
        $page_ids = get_posts([
            'post_type'      => 'page',
            'name'           => BIKE_WORKSHOP_SEASONAL_SLUG,
            'post_parent'    => 0,
            'post_status'    => 'any',
            'posts_per_page' => -1,
            'fields'         => 'ids',
            'orderby'        => 'ID',
            'order'          => 'ASC',
        ]);

        if ([] === $page_ids) {
            return;
        }

        $location = [];

        foreach ($page_ids as $page_id) {
            $location[] = [['param' => 'page', 'operator' => '==', 'value' => (string) $page_id]];
        }

        acf_add_local_field_group([
            'key'      => 'group_bw_seasonal_tune_up',
            'title'    => 'Seasonal tune-up',
            'fields'   => [
                [
                    'key'    => 'field_bw_tune_up_price_eur',
                    'label'  => 'Price',
                    'name'   => 'tune_up_price_eur',
                    'type'   => 'number',
                    'min'    => 1,
                    'step'   => 1,
                    'append' => 'EUR',
                ],
                [
                    'key'          => 'field_bw_tune_up_duration_min',
                    'label'        => 'Duration',
                    'name'         => 'tune_up_duration_min',
                    'type'         => 'number',
                    'instructions' => 'In minutes',
                    'min'          => 1,
                    'step'         => 1,
                    'append'       => 'min',
                ],
            ],
            'location' => $location,
        ]);
    },
);

add_filter(
    'render_block_core/post-content',
    static function (string $block_content, array $parsed_block, WP_Block $block): string {
        $classes = explode(' ', (string) ($parsed_block['attrs']['className'] ?? ''));
        $page_id = (int) ($block->context['postId'] ?? 0);

        // Only the marked block in templates/page.html: a Query Loop item carries the same postId.
        if (! in_array('bw-primary-content', $classes, true) || ! is_page() || $page_id !== get_queried_object_id()) {
            return $block_content;
        }

        $page = get_post($page_id);

        if (0 !== $page->post_parent || BIKE_WORKSHOP_SEASONAL_SLUG !== $page->post_name || post_password_required($page)) {
            return $block_content;
        }

        // ACF skips validation on drafts, so stored values are not trusted to be positive integers.
        $positive_int = ['options' => ['min_range' => 1]];
        $price        = filter_var(get_post_meta($page_id, 'tune_up_price_eur', true), FILTER_VALIDATE_INT, $positive_int);
        $minutes      = filter_var(get_post_meta($page_id, 'tune_up_duration_min', true), FILTER_VALIDATE_INT, $positive_int);

        $rows = [];

        if (false !== $price) {
            $rows[__('Price', 'bike-workshop')] = $price . ' EUR';
        }

        if (false !== $minutes) {
            $hours = intdiv($minutes, 60);
            $rest  = $minutes % 60;

            $rows[__('Duration', 'bike-workshop')] = 0 === $hours
                ? $minutes . ' min'
                : $hours . ' h' . (0 === $rest ? '' : ' ' . $rest . ' min');
        }

        if ([] === $rows) {
            return $block_content;
        }

        // Core renders an empty body as '' without the wrapper, so the values need their own marked wrapper.
        if ('' === $block_content) {
            $block_content = '<div class="entry-content wp-block-post-content bw-primary-content"></div>';
        }

        $end = strrpos($block_content, '</div>');

        if (false === $end) {
            return $block_content;
        }

        $details = '';

        foreach ($rows as $label => $value) {
            $details .= '<dt>' . esc_html($label) . '</dt><dd>' . esc_html($value) . '</dd>';
        }

        return substr_replace($block_content, '<div class="bw-tune-up-details"><dl>' . $details . '</dl></div>', $end, 0);
    },
    10,
    3,
);
