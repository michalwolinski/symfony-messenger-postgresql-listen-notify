<?php

declare(strict_types=1);

namespace App\Command;

use App\Message\Ping;
use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputArgument;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Output\OutputInterface;
use Symfony\Component\Messenger\MessageBusInterface;

#[AsCommand(name: 'app:send', description: 'Dispatch N pings at random gaps (default 50-400 ms)')]
final class SendPingsCommand extends Command
{
    public function __construct(private readonly MessageBusInterface $bus)
    {
        parent::__construct();
    }

    protected function configure(): void
    {
        $this->addArgument('count', InputArgument::REQUIRED)->addArgument('seed', InputArgument::OPTIONAL, '', '1')
            ->addArgument('minMs', InputArgument::OPTIONAL, '', '50')
            ->addArgument('maxMs', InputArgument::OPTIONAL, '', '400');
    }

    protected function execute(InputInterface $input, OutputInterface $output): int
    {
        mt_srand((int) $input->getArgument('seed'));
        $count = (int) $input->getArgument('count');
        for ($i = 1; $i <= $count; ++$i) {
            usleep(mt_rand((int) $input->getArgument('minMs') * 1000, (int) $input->getArgument('maxMs') * 1000));
            $this->bus->dispatch(new Ping($i, microtime(true)));
        }

        return Command::SUCCESS;
    }
}
