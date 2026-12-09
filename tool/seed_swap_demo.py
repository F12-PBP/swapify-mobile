#!/usr/bin/env python3
"""Create two demo swappers in a local Swapify backend.

Run it with the backend's Python, from the folder that contains manage.py:

    python path/to/swapify-mobile/tool/seed_swap_demo.py

Each run deletes and recreates only the accounts below, so the swap flow can be
tested again from the start. It refuses to run against a deployed database.
"""

import os
import sys

PASSWORD = 'SwapifyDemo123!'
USERS = {
    'swap_ana': (
        'Ana',
        [
            ('Vintage Cute Top', 'top', 'M', ['meetup', 'delivery']),
            ('Linen Shirt', 'top', 'L', ['meetup']),
            ('Knit Cardigan', 'outerwear', 'S', ['delivery']),
        ],
    ),
    'swap_budi': (
        'Budi',
        [
            ('Everyday Denim Jacket', 'outerwear', 'L', ['meetup', 'delivery']),
            ('Cream Knit Poncho', 'top', 'M', ['meetup']),
            ('Canvas Tote', 'bag', 'other', ['meetup', 'delivery']),
        ],
    ),
}


def main():
    sys.path.insert(0, os.getcwd())
    os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
    import django

    django.setup()
    from django.conf import settings
    from django.contrib.auth import get_user_model
    from django.db import transaction

    from apps.clothing_catalog.models import Clothing

    engine = settings.DATABASES['default']['ENGINE']
    if settings.PRODUCTION or not engine.endswith('sqlite3'):
        sys.exit('This script only runs against a local SQLite database.')

    with transaction.atomic():
        get_user_model().objects.filter(username__in=USERS).delete()
        for username, (name, pieces) in USERS.items():
            user = get_user_model().objects.create_user(username, password=PASSWORD)
            user.profile.display_name = name
            user.profile.onboarding_completed = True
            user.profile.save()
            for title, kind, size, methods in pieces:
                Clothing.objects.create(
                    owner=user,
                    name=title,
                    description='Demo piece for testing swaps.',
                    type=kind,
                    size=size,
                    condition='good',
                    exchange_methods=methods,
                )
    print(f'Ready: {", ".join(USERS)} (password: {PASSWORD})')


if __name__ == '__main__':
    main()
