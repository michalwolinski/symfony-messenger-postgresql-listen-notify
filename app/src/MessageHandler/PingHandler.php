<?php

declare(strict_types=1);

namespace App\MessageHandler;

use App\Message\Ping;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
final class PingHandler
{
    public function __invoke(Ping $ping): void
    {
        $now = microtime(true);
        file_put_contents('/tmp/lat.csv', sprintf("%d,%.6f\n", $ping->n, $now - $ping->sentAt), FILE_APPEND | LOCK_EX);
    }
}
