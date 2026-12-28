from django.conf import settings
from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):

    dependencies = [
        ('users', '0006_user_firebase_uid'),
    ]

    operations = [
        migrations.AddField(
            model_name='user',
            name='cancellation_review_required',
            field=models.BooleanField(default=False),
        ),
        migrations.AddField(
            model_name='user',
            name='cancellation_review_triggered_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='user',
            name='cancellation_review_trigger_count',
            field=models.IntegerField(default=0),
        ),
        migrations.AddField(
            model_name='user',
            name='cancellation_reviewed_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='user',
            name='cancellation_review_note',
            field=models.TextField(blank=True),
        ),
        migrations.AddField(
            model_name='user',
            name='cancellation_reviewed_by',
            field=models.ForeignKey(
                blank=True,
                null=True,
                on_delete=django.db.models.deletion.SET_NULL,
                related_name='cancellation_reviews',
                to=settings.AUTH_USER_MODEL,
            ),
        ),
    ]
