<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
use InvalidArgumentException;
/** Renders {placeholder} templates. Unknown placeholders fail loudly instead of sending blanks. GPL-3.0. */
final class TemplateRenderer {
    /** @param array<string,scalar> $vars */
    public static function render(string $template, array $vars): string {
        $missing = [];
        $out = preg_replace_callback('/\{([a-z][a-z0-9_]*)\}/', function ($m) use ($vars, &$missing) {
            $k = $m[1];
            if (!array_key_exists($k, $vars)) { $missing[] = $k; return $m[0]; }
            return (string)$vars[$k];
        }, $template);
        if ($missing) throw new InvalidArgumentException('missing template vars: '.implode(',', array_unique($missing)));
        return $out ?? $template;
    }
}
