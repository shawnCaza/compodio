<?php

function show_description_text(?string $description): ?string
{
    if ($description === null) {
        return null;
    }

    // Older database exports and deployed scrapers can still supply HTML.
    $left_angle = '(?:<|&lt;|&#0*60;|&#x0*3c;)';
    $right_angle = '(?:>|&gt;|&#0*62;|&#x0*3e;)';
    do {
        $previous = $description;
        // Preserve typed guillemets before stripping HTML.
        $description = preg_replace(
            "~{$left_angle}{2}((?:(?!{$left_angle}|{$right_angle})[^\r\n])+){$right_angle}{2}~i",
            '«$1»',
            $description
        );
        if (preg_match('~</?[a-z][\w:.-]*(?=[\s/>]|$)|<!--|<!doctype\b~i', $description)) {
            $description = preg_replace(
                '~<(script|style|template|iframe|form)\b[^>]*>.*?(?:</\1\s*>|$)|<!--.*?(?:-->|$)~is',
                '',
                $description
            );
            $description = preg_replace('~<(?:br|hr)\b[^>]*>~i', "\n", $description);
            $description = preg_replace(
                '~</?(?:p|div|section|article|blockquote|center|li|ul|ol|table|tr|h[1-6])\b[^>]*>~i',
                "\n\n",
                $description
            );
            $description = preg_replace('~</?(?:td|th)\b[^>]*>~i', ' ', $description);
            $description = strip_tags($description);
        }
        $description = html_entity_decode($description, ENT_QUOTES | ENT_HTML5, 'UTF-8');
    } while ($description !== $previous);

    $description = str_replace(["\r\n", "\r", "\u{00A0}"], ["\n", "\n", ' '], $description);
    $description = preg_replace('/^[ \t]+|[ \t]+$/m', '', $description);
    return trim(preg_replace('/\n{3,}/', "\n\n", $description));
}

function show_card_description_text(array $show): array
{
    $show['desc'] = show_description_text($show['desc']);
    return $show;
}
