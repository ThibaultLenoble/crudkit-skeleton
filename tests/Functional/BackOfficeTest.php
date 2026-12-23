<?php

declare(strict_types=1);

namespace App\Tests\Functional;

use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

/**
 * The back-office of CrudKit answers: an anonymous visitor is sent to its login form.
 */
final class BackOfficeTest extends WebTestCase
{
    public function testAnonymousVisitorIsSentToTheLoginForm(): void
    {
        $client = self::createClient();

        $client->request('GET', '/admin/');

        self::assertResponseRedirects('/admin/login');
    }

    public function testLoginFormIsProtectedByCsrf(): void
    {
        $client = self::createClient();

        $client->request('GET', '/admin/login');

        self::assertResponseIsSuccessful();
        self::assertSelectorExists('form input[name="_csrf_token"]');
    }
}
