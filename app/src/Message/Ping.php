<?php

declare(strict_types=1);

namespace App\Message;

final readonly class Ping
{
    public function __construct(public int $n, public float $sentAt)
    {
    }
}
