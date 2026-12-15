"""Bite-sized localized Learn lessons (Wudu, Salah, Pillars, Tajweed) for Daily Zikr."""

from __future__ import annotations

import json

LEARN_LESSONS: list[tuple[int, str, int, str]] = [
    (
        1,
        "wudu",
        1,
        json.dumps(
            {
                "en": [
                    {"title": "1. Intention & Bismillah", "body": "Make a silent intention (niyyah) in your heart for purification and begin by saying Bismillah."},
                    {"title": "2. Hands, Mouth & Nose", "body": "Wash both hands up to the wrists 3 times. Rinse your mouth and gently sniff water into the nostrils and blow it out 3 times."},
                    {"title": "3. Face & Forearms", "body": "Wash the entire face from hairline to chin and ear to ear 3 times. Wash the right forearm up to and including the elbow 3 times, then the left."},
                    {"title": "4. Head, Ears & Feet", "body": "Wipe wet hands over the head once (front to back) and clean the ears. Wash the right foot up to and including the ankle 3 times, then the left."},
                ],
                "ar": [
                    {"title": "١. النية والتسمية", "body": "استحضر نية الوضوء في قلبك ثم قل: بسم الله."},
                    {"title": "٢. الكفّان والمضمضة والاستنشاق", "body": "اغسل كفيك إلى الرسغين ثلاثاً، ثم تمضمض واستنشق واستنثر ثلاث مرات."},
                    {"title": "٣. الوجه واليدان إلى المرفقين", "body": "اغسل وجهك كاملاً ثلاثاً، ثم اغسل ذراعك اليمنى مع المرفق ثلاثاً ثم اليسرى."},
                    {"title": "٤. مسح الرأس والأذنين وغسل الرجلين", "body": "امسح رأسك بماء جديد مرة واحدة وأذنيك، ثم اغسل قدمك اليمنى مع الكعب ثلاثاً ثم اليسرى."},
                ],
                "ur": [
                    {"title": "۱۔ نیت اور بسم اللہ", "body": "دل میں طہارت کی نیت کریں اور بسم اللہ کہہ کر آغاز کریں۔"},
                    {"title": "۲۔ ہاتھ، کلی اور ناک", "body": "دونوں ہاتھ گٹوں تک تین بار دھوئیں، پھر تین بار کلی کریں اور ناک میں پانی ڈال کر صاف کریں۔"},
                    {"title": "۳۔ چہرہ اور کہنیاں", "body": "پورا چہرہ تین بار دھوئیں، پھر دایاں اور بایاں بازو کہنیوں سمیت تین تین بار دھوئیں۔"},
                    {"title": "۴۔ مسح اور پاؤں", "body": "سر اور کانوں کا ایک بار مسح کریں، پھر دایاں اور بایاں پاؤں ٹخنوں سمیت تین تین بار دھوئیں۔"},
                ],
                "tr": [
                    {"title": "1. Niyet ve Besmele", "body": "Kalbinizde abdest almaya niyet edin ve Besmele çekerek başlayın."},
                    {"title": "2. Eller, Ağız ve Burun", "body": "Ellerinizi bileklere kadar 3 kez yıkayın. Ağzınıza ve burnunuza 3 kez su verin."},
                    {"title": "3. Yüz ve Kollar", "body": "Yüzünüzü 3 kez yıkayın. Önce sağ, sonra sol kolu dirseklerle birlikte 3'er kez yıkayın."},
                    {"title": "4. Baş, Kulaklar ve Ayaklar", "body": "Başınızı ve kulaklarınızı bir kez meshedin. Önce sağ, sonra sol ayağı topuklarla birlikte 3'er kez yıkayın."},
                ],
                "id": [
                    {"title": "1. Niat & Bismillah", "body": "Berniat dalam hati untuk bersuci dan mulailah dengan membaca Bismillah."},
                    {"title": "2. Tangan, Mulut & Hidung", "body": "Basuh kedua telapak tangan 3 kali, lalu berkumur dan bersihkan hidung masing-masing 3 kali."},
                    {"title": "3. Wajah & Lengan", "body": "Basuh seluruh wajah 3 kali, lalu basuh lengan kanan hingga siku 3 kali, kemudian lengan kiri."},
                    {"title": "4. Kepala, Telinga & Kaki", "body": "Usap kepala dan telinga satu kali, lalu basuh kaki kanan hingga mata kaki 3 kali, kemudian kaki kiri."},
                ],
                "fr": [
                    {"title": "1. Intention & Bismillah", "body": "Formulez l'intention dans votre cœur de vous purifier et commencez par dire Bismillah."},
                    {"title": "2. Mains, bouche et nez", "body": "Lavez les deux mains jusqu'aux poignets 3 fois, rincez la bouche et le nez 3 fois."},
                    {"title": "3. Visage et avant-bras", "body": "Lavez tout le visage 3 fois, puis le bras droit jusqu'au coude 3 fois, puis le gauche."},
                    {"title": "4. Tête, oreilles et pieds", "body": "Essuyez la tête et les oreilles une fois, puis lavez le pied droit jusqu'à la cheville 3 fois, puis le gauche."},
                ],
            },
            ensure_ascii=False,
        ),
    ),
    (
        2,
        "salah",
        1,
        json.dumps(
            {
                "en": [
                    {"title": "1. Facing Qibla & Takbir", "body": "Stand calmly facing the Qibla, raise your hands, and say Allahu Akbar to enter prayer."},
                    {"title": "2. Al-Fatihah & Qur'an", "body": "Recite Surah Al-Fatihah in every rak'ah, followed by another surah or verses in the first two rak'ahs."},
                    {"title": "3. Ruku (Bowing) & Standing", "body": "Bow with a flat back saying Subhana Rabbiyal-'Azim (3x), then rise upright saying Sami'Allahu liman hamidah, Rabbana wa lakal-hamd."},
                    {"title": "4. Sujud, Tashahhud & Taslim", "body": "Prostrate twice per rak'ah saying Subhana Rabbiyal-A'la (3x). Sit for Tashahhud & Salawat, then conclude with As-salamu 'alaykum wa rahmatullah right and left."},
                ],
                "ar": [
                    {"title": "١. استقبال القبلة وتكبيرة الإحرام", "body": "استقبل القبلة بخشوع، وارفع يديك قائلاً: الله أكبر."},
                    {"title": "٢. الفاتحة وما تيسر من القرآن", "body": "اقرأ الفاتحة في كل ركعة، وما تيسر من القرآن في الركعتين الأوليين."},
                    {"title": "٣. الركوع والاعتدال", "body": "اركع وقل: سبحان ربي العظيم ثلاثاً، ثم اعتدل قائلاً: سمع الله لمن حمده، ربنا ولك الحمد."},
                    {"title": "٤. السجود والتشهد والتسليم", "body": "اسجد سجدتين وقل: سبحان ربي الأعلى ثلاثاً، ثم اجلس للتشهد والصلاة الإبراهيمية وسلّم يميناً ويساراً."},
                ],
                "ur": [
                    {"title": "۱۔ قبلہ رخ اور تکبیر تحریمہ", "body": "قبلہ رخ ہو کر سکون سے کھڑے ہوں اور اللہ اکبر کہہ کر نماز شروع کریں۔"},
                    {"title": "۲۔ سورہ فاتحہ اور قراءت", "body": "ہر رکعت میں سورہ فاتحہ اور پہلی دو رکعتوں میں کوئی سورت یا آیات پڑھیں۔"},
                    {"title": "۳۔ رکوع اور قومہ", "body": "رکوع میں تین بار سبحان ربی العظیم کہیں، پھر سمع اللہ لمن حمدہ ربنا ولک الحمد کہتے ہوئے سیدھے کھڑے ہوں۔"},
                    {"title": "۴۔ سجدہ، تشہد اور سلام", "body": "ہر رکعت میں دو سجدے کریں (سبحان ربی الاعلیٰ)، تشہد و درود کے بعد دائیں بائیں سلام پھیریں۔"},
                ],
                "tr": [
                    {"title": "1. Kıble ve İftitah Tekbiri", "body": "Kıbleye yönelin, niyet edin ve Allahu Ekber diyerek namaza başlayın."},
                    {"title": "2. Fatiha ve Kıraat", "body": "Her rekatta Fatiha Suresi'ni ve ilk iki rekatta Kur'an'dan bir sure veya ayetler okuyun."},
                    {"title": "3. Rükû ve Kıyam", "body": "Rükûda 3 kez Sübhâne Rabbiyel-Azîm deyin; doğrulurken Semiallahu limen hamideh, Rabbena ve lekel hamd deyin."},
                    {"title": "4. Secde, Tahiyyat ve Selam", "body": "İki secde yapıp 3 kez Sübhâne Rabbiyel-A'lâ deyin. Tahiyyat ve Salli-Barik sonrası sağa ve sola selam verin."},
                ],
                "id": [
                    {"title": "1. Menghadap Kiblat & Takbiratul Ihram", "body": "Berdiri tenang menghadap Kiblat dan ucapkan Allahu Akbar untuk memulai shalat."},
                    {"title": "2. Al-Fatihah & Ayat Al-Qur'an", "body": "Baca Al-Fatihah di setiap rakaat, diikuti surah atau ayat pilihan pada dua rakaat pertama."},
                    {"title": "3. Rukuk & I'tidal", "body": "Rukuk dengan tuma'ninah membaca Subhana Rabbiyal-'Azim (3x), lalu bangkit membaca Sami'Allahu liman hamidah."},
                    {"title": "4. Sujud, Tasyahud & Salam", "body": "Lakukan dua sujud dengan Subhana Rabbiyal-A'la (3x). Duduk Tasyahud & Shalawat lalu tutup dengan salam ke kanan dan kiri."},
                ],
                "fr": [
                    {"title": "1. Face à la Qibla & Takbir", "body": "Tenez-vous sereinement face à la Qibla et dites Allahu Akbar pour entrer en prière."},
                    {"title": "2. Al-Fatihah & récitation", "body": "Récitez Al-Fatihah à chaque unité, suivie d'une sourate dans les deux premières unités."},
                    {"title": "3. Inclinaison (Ruku)", "body": "Inclinez-vous en disant Subhana Rabbiyal-'Azim (3x), puis relevez-vous en louant Allah."},
                    {"title": "4. Prosternation, Tachahhoud & Salut", "body": "Prosternez-vous deux fois (Subhana Rabbiyal-A'la 3x), puis terminez après le Tachahhoud par le Salam à droite et à gauche."},
                ],
            },
            ensure_ascii=False,
        ),
    ),
    (
        3,
        "pillars",
        1,
        json.dumps(
            {
                "en": [
                    {"title": "1. Shahadah (Testimony of Faith)", "body": "Bearing witness that none has the right to be worshipped except Allah, and Muhammad is His Messenger."},
                    {"title": "2. Salah (Five Daily Prayers)", "body": "Establishing Fajr, Dhuhr, Asr, Maghrib, and Isha daily as an anchor of remembrance and gratitude."},
                    {"title": "3. Zakat (Purifying Alms)", "body": "Giving 2.5% annually on qualifying surplus savings and assets above Nisab to support those in need."},
                    {"title": "4. Sawm (Fasting Ramadan) & 5. Hajj", "body": "Fasting from dawn to sunset during Ramadan, and performing pilgrimage to Makkah once in a lifetime if able."},
                ],
                "ar": [
                    {"title": "١. الشهادتان", "body": "شهادة أن لا إله إلا الله وأن محمداً رسول الله."},
                    {"title": "٢. إقام الصلاة", "body": "المحافظة على الصلوات الخمس المفروضة في أوقاتها."},
                    {"title": "٣. إيتاء الزكاة", "body": "إخراج ٢.٥٪ من المال البالغ للنصاب بعد حولان الحول لمستحقيه."},
                    {"title": "٤. صوم رمضان و٥. حج البيت", "body": "صيام شهر رمضان، وحج بيت الله الحرام لمن استطاع إليه سبيلاً."},
                ],
                "ur": [
                    {"title": "۱۔ کلمہ شہادت", "body": "گواہی دینا کہ اللہ کے سوا کوئی معبود نہیں اور محمد ﷺ اللہ کے رسول ہیں۔"},
                    {"title": "۲۔ نماز قائم کرنا", "body": "روزانہ پانچ وقت کی فرض نمازیں خشوع و خضوع سے ادا کرنا۔"},
                    {"title": "۳۔ زکوٰۃ ادا کرنا", "body": "نصاب پورا ہونے پر سالانہ ۲.۵٪ زکوٰۃ مستحقین کو دینا۔"},
                    {"title": "۴۔ رمضان کے روزے اور ۵۔ حج", "body": "رمضان کے روزے رکھنا اور استطاعت ہونے پر زندگی میں ایک بار بیت اللہ کا حج کرنا۔"},
                ],
                "tr": [
                    {"title": "1. Kelime-i Şehadet", "body": "Allah'tan başka ilah olmadığına ve Hz. Muhammed'in (s.a.v.) O'nun elçisi olduğuna şahitlik etmek."},
                    {"title": "2. Namaz Kılmak", "body": "Günde beş vakit namazı vaktinde ve huşu ile eda etmek."},
                    {"title": "3. Zekat Vermek & 4. Oruç", "body": "Nisap miktarı malın %2,5'ini zekat olarak vermek ve Ramazan ayında oruç tutmak."},
                    {"title": "5. Hacca Gitmek", "body": "Maddi ve bedeni imkanı olan her Müslümanın ömründe bir kez Kâbe'yi ziyaret etmesi."},
                ],
                "id": [
                    {"title": "1. Syahadat", "body": "Bersaksi bahwa tiada Tuhan selain Allah dan Nabi Muhammad adalah utusan Allah."},
                    {"title": "2. Shalat Lima Waktu", "body": "Menjaga shalat wajib lima waktu setiap hari sebagai tiang agama."},
                    {"title": "3. Zakat & 4. Puasa Ramadhan", "body": "Menunaikan zakat 2,5% atas harta yang mencapai nisab dan berpuasa di bulan Ramadhan."},
                    {"title": "5. Ibadah Haji", "body": "Menunaikan haji ke Baitullah sekali seumur hidup bagi yang mampu."},
                ],
                "fr": [
                    {"title": "1. La Chahada", "body": "Attester qu'il n'y a de divinité digne d'adoration qu'Allah et que Muhammad est Son Messager."},
                    {"title": "2. La Prière (Salat)", "body": "Accomplir les cinq prières quotidiennes comme lien constant avec le Créateur."},
                    {"title": "3. La Zakat & 4. Le Jeûne du Ramadan", "body": "Verser l'aumône purificatrice (2,5 %) au-delà du Nisab et jeûner le mois de Ramadan."},
                    {"title": "5. Le Pèlerinage (Hajj)", "body": "Accomplir le pèlerinage à La Mecque une fois dans sa vie si l'on en a les moyens."},
                ],
            },
            ensure_ascii=False,
        ),
    ),
    (
        4,
        "tajweed",
        1,
        json.dumps(
            {
                "en": [
                    {"title": "1. Ghunnah (Nasal Resonance)", "body": "Hold a gentle nasal hum for 2 counts on doubled Noon (نّ) and Meem (مّ)."},
                    {"title": "2. Qalqalah (Echoing Bounce)", "body": "Pronounce ق ط ب ج د with a crisp echoing bounce when carrying a sukoon or stopping on them."},
                    {"title": "3. Madd (Elongation)", "body": "Natural Madd stretches for 2 vowel counts; longer Madd stretches 4–6 counts before a hamzah or sukoon."},
                ],
                "ar": [
                    {"title": "١. الغنّة", "body": "صوت رنين يخرج من الخيشوم بمقدار حركتين عند النون والميم المشددتين."},
                    {"title": "٢. القلقلة", "body": "اهتزاز واضح في حروف (قطب جد) عند سكونها أو الوقف عليها."},
                    {"title": "٣. المد الطبيعي والفرعي", "body": "يمد المد الطبيعي حركتين، ويمد الفرعي ٤ إلى ٦ حركات عند الهمز أو السكون."},
                ],
                "ur": [
                    {"title": "۱۔ غنہ", "body": "مشدد نون (نّ) اور میم (مّ) پر ناک میں دو حرکات کی مقدار آواز ٹھہرانا۔"},
                    {"title": "۲۔ قلقلہ", "body": "حروفِ قلقلہ (ق ط ب ج د) پر سکون یا وقف کی حالت میں واضح گونج کے ساتھ ادائیگی۔"},
                    {"title": "۳۔ مد", "body": "مدِ اصلی کو دو حرکات اور ہمزہ یا سکون کی صورت میں ۴ سے ۶ حرکات تک کھینچ کر پڑھنا۔"},
                ],
                "tr": [
                    {"title": "1. Gunne", "body": "Şeddeli Nun (نّ) ve Mim (مّ) harflerinde sesi genizde 2 hareke tutmak."},
                    {"title": "2. Kalkale", "body": "ق ط ب ج د harfleri cezimli olduğunda sesi vurgulu ve yankılı çıkarmak."},
                    {"title": "3. Med (Uzatma)", "body": "Tabii meddi 2 hareke, hemze veya sükûn geldiğinde 4-6 hareke uzatmak."},
                ],
                "id": [
                    {"title": "1. Ghunnah", "body": "Menahan dengungan lembut di pangkal hidung selama 2 harakat pada Nun (نّ) dan Mim (مّ) bertasydid."},
                    {"title": "2. Qalqalah", "body": "Memantulkan bunyi huruf ق ط ب ج د saat bersukun atau waqaf."},
                    {"title": "3. Madd (Panjang Bacaan)", "body": "Madd Thabi'i dibaca 2 harakat; Madd Far'i dipanjangkan 4–6 harakat saat bertemu hamzah atau sukun."},
                ],
                "fr": [
                    {"title": "1. La Ghunnah", "body": "Maintenir une résonance nasale de 2 temps sur le Noun (نّ) et le Mim (مّ) doublés."},
                    {"title": "2. La Qalqalah", "body": "Faire rebondir nettement les lettres ق ط ب ج د lorsqu'elles portent un soukoun ou à l'arrêt."},
                    {"title": "3. Le Madd (Allongement)", "body": "Allonger de 2 temps pour le Madd naturel, et 4 à 6 temps devant une hamza ou un soukoun."},
                ],
            },
            ensure_ascii=False,
        ),
    ),
]
