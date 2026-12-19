-- Researched show descriptions, prepared 2026-12-18 against the local export.
-- Apply to the intended compodio database, not a production database by accident.
-- This migration is safe to rerun. Existing descriptions and existing AI descriptions
-- are not overwritten. The backfill is restricted to matching show names and stations.
-- Source URLs are retained in comments for auditing; they are not show ext_links.
SET NAMES utf8mb4;
SET @ai_desc_ddl = IF(
    EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = DATABASE() AND table_name = 'shows'
          AND column_name = 'ai_desc'
    ),
    'DO 0',
    'ALTER TABLE shows ADD COLUMN ai_desc VARCHAR(1000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL'
);
PREPARE ai_desc_stmt FROM @ai_desc_ddl;
EXECUTE ai_desc_stmt;
DEALLOCATE PREPARE ai_desc_stmt;

DROP TEMPORARY TABLE IF EXISTS researched_ai_descriptions;
CREATE TEMPORARY TABLE researched_ai_descriptions (
    source VARCHAR(40) NOT NULL,
    showName VARCHAR(250) NOT NULL,
    ai_desc VARCHAR(1000) NOT NULL,
    PRIMARY KEY (source, showName)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;

INSERT INTO researched_ai_descriptions (source, showName, ai_desc) VALUES
    -- https://www.4zzz.org.au/program/local-glow
    ('4zzz', 'Local Glow', 'Music by Brisbane and Queensland artists, with playlists spanning the local independent music scene.'),
    -- https://4zzz.org.au/program/the-raveyard/2026-06-20%2002%3A00%3A00/
    ('4zzz', 'The RAVEYARD', 'A late-night dance music mix featuring rave and club sounds, including house, drum and bass and psychedelic trance, with occasional hip-hop.'),
    -- https://4zzz.org.au/program/the-arrivals-lounge
    ('4zzz', 'The Arrivals Lounge', 'Rotating presenters play a selection of local and Australian music, including independent rock, punk and pop.'),
    -- https://4zzz.org.au/program/artache
    ('4zzz', 'ARTache', 'Interviews and conversations about Brisbane''s performing arts and other creative projects, accompanied by independent music.'),
    -- https://www.4zzz.au/program/feedback-loop
    ('4zzz', 'Feedback Loop', 'Soph and Immy play independent rock, punk and alternative music, with interviews and appearances by local bands.'),
    -- https://www.4zzz.org.au/program/the-raverend
    ('4zzz', 'The Raverend', 'A late-night selection of experimental and electronic music, including Australian independent releases.'),
    -- https://linktr.ee/theantiroom
    ('4zzz', 'The Anti Room', 'Jack Montague speaks with writers and features writing on community radio.'),
    -- https://4zzz.org.au/program/the-west-line
    ('4zzz', 'The West Line', 'A music mix with local Brisbane and Australian independent artists, including alternative and rock selections.'),
    -- https://4zzz.org.au/program/the-hangover
    ('4zzz', 'The Hangover', 'A varied selection of rock, punk and other music, with a strong presence of Australian and Brisbane artists.'),
    -- https://www.4zzz.org.au/program/femme-fatale
    ('4zzz', 'Femme Fatale', 'Music from independent and alternative artists, with interviews featuring local bands and musicians.'),
    -- https://4zzz.org.au/program/dirty-laundry
    ('4zzz', 'Dirty Laundry', 'An overnight mix of independent rock, alternative pop, punk and other sounds, with a strong emphasis on Australian and local artists.'),
    -- https://www.cfru.ca/shows/
    ('cfru', 'Here Today', 'New releases by emerging and established musicians, with an emphasis on Canadian artists.'),
    -- https://uptophiphop.wordpress.com/radio-schedule/ | https://www.cfru.ca/archives/page/2/
    ('cfru', 'Digital Statik', 'A hip-hop music programme hosted by DJ Julz.'),
    -- https://www.cfru.ca/wp-content/uploads/2021/12/Programming-Department-Year-End-Review-2021.pdf#page=2
    ('cfru', 'Neighbouring Sounds', 'A continuous, curated flow of music from around the world, bringing complementary sounds together into a single mix.'),
    -- https://podcasts.apple.com/ca/podcast/cfru-mobile-community-radio/id1093504138
    ('cfru', 'CFRU Mobile Community Radio Show', 'Interviews and recordings made in the Guelph community through CFRU’s mobile radio initiative, bringing local voices and community experiences to the air.'),
    -- https://www.cfru.ca/wp-content/uploads/2023/12/Programming-Department-Year-End-Review-2023.pdf#page=1
    ('cfru', 'Eclectic Selections', 'Karim Mosna combines in-depth interviews with music selections spanning a variety of genres.'),
    -- https://www.cfru.ca/wp-content/uploads/2023/12/Programming-Department-Year-End-Review-2023.pdf#page=2
    ('cfru', 'Neighbouring Sounds: Manufactured Ecosystems', 'A special one-off sound collage by J. Shea-Carter, presented under the Neighbouring Sounds banner.'),
    -- https://www.cfru.ca/wp-content/uploads/2023/12/Volunteer-and-Mobile-Studio-Coordinator-Year-End-Report-2023.pdf#page=3
    ('cfru', 'Campus Friends', 'Young adults participating in the University of Guelph Campus Friends programme create radio with interviews, music selections and stories from their own experiences.'),
    -- https://www.reddit.com/r/WaterlooRaveCommunity/comments/1wr8tyv/nizzy_in_the_city_cfru/ | https://www.cfru.ca/2026/02/?post_type=mcm_recording
    ('cfru', 'Nizzy in the City', 'A weekly rave music show featuring electronic dance music and DJ selections.'),
    -- https://www.theburninghell.com/luna-fm
    ('cfru', 'Luna FM', 'A fictional radio serial by The Burning Hell, set at a lunar radio station, blending a story about its DJ with space-themed songs and imagined broadcasts.'),
    -- https://archive.ncra.ca/rvf
    ('cfru', 'Rendez-vous de la Francophonie', 'Programming on Francophone culture in Guelph and the surrounding area, including local French-language events and education.'),
    -- https://radiowaterloo.ca/about-our-shows/syndicated-shows/
    ('cfru', 'ENTRE ARTISTES – TOUT POUR LA MUSIQUE', 'A recorded concert featuring performances from the Tout pour la musique Francophone music event.'),
    -- https://www.cfru.ca/shows/
    ('cfru', 'Top Fives Tonight', 'DJ Gavaguy assembles three themed top-five music lists per episode, exploring playful, obscure and varied musical connections.'),
    -- https://www.cfru.ca/shows/
    ('cfru', 'Last Evenings on Earth', 'Music and interviews exploring how geography, regional identity and globalization shape music and culture, with particular attention to Canada.'),
    -- https://www.cfru.ca/shows/
    ('cfru', 'Rhythm 8', 'Rock and shoegaze, with distorted guitars, hazy vocals and attention to newer artists in the genre.'),
    -- https://www.cfru.ca/wp-content/uploads/2021/12/Programming-Department-Year-End-Review-2021.pdf#page=3
    ('cfru', 'Synths Always', 'A four-part series exploring the development and history of electronic music.'),
    -- https://www.cfru.ca/shows/
    ('cfru', 'Trail Mix Radio', 'A mix of indie, alternative music and other discoveries with an outdoors-inspired atmosphere.'),
    -- https://ciut.fm/clubned/
    ('ciut', 'Club Ned', 'An overnight music mix presented by DB Hawkes.'),
    -- https://ckut.ca/playlists/DO
    ('ckut', 'Metro-Boulot-Dodo', 'A programme in CKUT’s Hersay series addressing feminism and student life, with interviews among its broadcasts.'),
    -- https://kfai.org/program/the-ultrasonic-gin-tonic/
    ('kfai', 'The UltraSonic Gin & Tonic', 'An eclectic mix ranging from electronica and jazz to pop.'),
    -- https://kfai.org/program/stranger-radio/
    ('kfai', 'STRANGER RADIO', 'An adventurous selection of international and experimental sounds, including Afrobeat, jazz, disco, folk, electronic music and field recordings.'),
    -- https://programming.weru.org/KFAI/show/87837/Desert-Islands
    ('kfai', 'Desert Islands', 'Each episode features a guest''s favourite records, with host Doc creating a mixtape from their choices, often spanning indie rock, Americana, pop and punk.'),
    -- https://kfai.org/program/skatetown-usa/
    ('kfai', 'Skatetown USA', 'A disco music show with DJ TJ, including occasional nu-disco selections.'),
    -- https://kfai.org/program/views-from-the-ground/ | https://open.spotify.com/show/55yphaUCmttfdRmbvEaEJl
    ('kfai', 'Views From The Ground', 'Donald Hooker covers local protests, politics, public affairs and the work of local artists in the Minneapolis–Saint Paul area.'),
    -- https://kfai.org/programs/
    ('kfai', 'Shadow Planet', 'A late-night music programme focusing on metal and rock.'),
    -- https://kfai.org/program/everythingminnesota/
    ('kfai', 'Everything Minnesota Music', 'Music by Minnesota artists across styles including rock, blues, jazz, hip-hop, pop and electronic music.'),
    -- https://kfai.org/programs/
    ('kfai', 'SNIT Eritrean Radio', 'Programming for the Eritrean community, with a focus on Eritrean and African interests.'),
    -- https://kfai.org/program/roomforone/
    ('kfai', 'Abbi''s Room For One', 'Abbi Allan plays garage rock, indie rock, new wave, post-punk, punk and power pop.'),
    -- https://kfai.org/program/soultoolsradio/
    ('kfai', 'Soul Tools Radio', 'Reggie Reg explores hip-hop music, arts and culture, alongside interviews.'),
    -- https://kfai.org/programs/
    ('kfai', 'Rockula Radio', 'Heavy music, including black metal, death metal, doom, grindcore, sludge and thrash.'),
    -- https://www.rinse.fm/shows/collette-warren
    ('kool', 'Collette Warren', 'Drum and bass selections from Collette Warren.'),
    -- https://www.rinse.fm/shows/ck3
    ('kool', 'CK3', 'Drum and bass DJ sets featuring CK3.'),
    -- https://www.rinse.fm/shows/dj-kane
    ('kool', 'DJ Kane', 'Drum and bass music with DJ Kane and guests.'),
    -- https://www.rinse.fm/shows/gifta-2
    ('kool', 'Gifta', 'Drum and bass mixes from Gifta.'),
    -- https://www.rinse.fm/shows/kool-originals
    ('kool', 'Kool Originals', 'Drum and bass mixes from the Kool Originals series.'),
    -- https://www.rinse.fm/shows/laurie-charlesworth
    ('kool', 'Laurie Charlesworth', 'A show from drum and bass presenter Laurie Charlesworth focusing on the drum and bass scene.'),
    -- https://www.rinse.fm/episodes/monaghan-04-12-2026-1700
    ('kool', 'Monaghan', 'Jungle and drum and bass, including rollers, selected by Monaghan.'),
    -- https://www.rinse.fm/shows/the-jinx
    ('kool', 'The Jinx', 'Hardcore music and DJ sets from The Jinx as part of Kool Originals.'),
    -- https://www.rinse.fm/shows/spearhead-records
    ('kool', 'Spearhead Records', 'Drum and bass selections associated with Spearhead Records.'),
    -- https://www.rinse.fm/shows/vxgro
    ('kool', 'VXRGO', 'Old and new jungle, including ragga-, soul- and acid house-influenced tracks.'),
    -- https://www.rinse.fm/shows/sounds-of-ukraine
    ('kool', 'Sounds of Ukraine', 'Drum and bass mixes showcasing Sounds of Ukraine.'),
    -- https://www.rinse.fm/shows/mc-remadee
    ('kool', 'MC Remadee', 'Drum and bass programming featuring MC Remadee.'),
    -- https://www.rinse.fm/shows/eastman
    ('kool', 'Eastman', 'A selection of reggae, rare groove and revival music.'),
    -- https://www.rinse.fm/shows/devious-d
    ('kool', 'Devious D', 'Drum and bass selections from Devious D.'),
    -- https://kzsu.stanford.edu/?direct=true
    ('kzsu', 'Lost Civilization', 'Classic rock that influenced jazz fusion, alongside later and more contemporary artists in the fusion tradition.'),
    -- https://www.mixcloud.com/MHzKZSU/mhz-presents-the-art-of-the-break-earworm-v7-ode-to-juan-atkins-111526/
    ('kzsu', 'MHz presents: Art of The Break - EARWORM 7 - Ode to Juan Atkins - 11.15.26', 'An all-vinyl DJ mix featuring funk, soul, disco and boogie, including a tribute to Detroit techno pioneer Juan Atkins.'),
    -- https://www.mixcloud.com/MSMOOTH/the-urban-innercity-experience-031723-reggae-vibes-classic-hip-hop-vibes/
    ('kzsu', 'The Urban Innercity Experience', 'Mixes from DJ M-Smooth featuring reggae and classic hip-hop.'),
    -- https://kzsu.stanford.edu/
    ('kzsu', 'The Library', 'A live mix of old and new music drawn from a wide range of genres.'),
    -- https://www.mixcloud.com/lylradio/mov%C3%A9-temps-w-jonathan-280526/
    ('lyl', 'Mové Temps', 'Des sélections explorant les musiques dansantes caribéennes, notamment le dancehall et le zess de Trinidad, ainsi que leurs liens avec les styles de club américains.'),
    -- https://www.mixcloud.com/lylradio/intimate-cosmologies-gomgo-26112026/
    ('lyl', 'Intimate Cosmologies', 'Des mixes d''Aesthesis et de ses invités explorant notamment l''ambient, le downtempo, le dub et la drum and bass.'),
    -- https://www.mixcloud.com/lylradio/xiel0-saga-f0xxi-invite-deborah-t-19112026/
    ('lyl', 'xiel0 saga', 'Une émission de f0xxi mêlant musiques expérimentales et intimistes, avec des sélections de néo-folk, de rock spatial et de musique de chambre, ainsi que des entretiens et de la poésie.'),
    -- https://lyl.live/show/Cannibal-dub
    ('lyl', 'Cannibal Dub', 'Des mixes de Vital et Salma Rosa consacrés au dubstep, à la bass music et au steppers.'),
    -- https://lyl.live/episode/dubwise-records-2026-11-05
    ('lyl', 'Dubwise Records', 'Des sélections de disques explorant les différentes formes du dub, notamment le reggae, le dub techno et l''ambient.'),
    -- https://lyl.live/show/donny-vegas
    ('lyl', 'Donny Vegas', 'Des sélections éclectiques allant du post-rock, du shoegaze et du folk aux musiques électroniques expérimentales.'),
    -- https://www.mixcloud.com/lylradio/turquoise-and-black-karen-gwyer-03122026/
    ('lyl', 'Turquoise and Black', 'Des sélections de Karen Gwyer autour de la house et de la techno, notamment des classiques de Detroit.'),
    -- https://lyl.live/show/emo-crystal-cult
    ('lyl', 'Emo Crystal Cult', 'Des sélections mêlant musiques électroniques et contemporaines, ambient, R&B, rap, musique classique moderne et spoken word.'),
    -- https://refugeworldwide.com/radio/the-breakfast-show-byron-yeates-12-dec-2026 | https://refugeworldwide.com/radio/the-breakfast-show-ady
    ('refuge', 'The Breakfast Show', 'A rotating selection of morning music presented by different DJs, ranging from soul and ambient sounds to shoegaze, synth pop and electronic music.'),
    -- https://refugeworldwide.com/radio/frozillamania | https://bandcamp.com/mosesmawila
    ('refuge', 'FROZILLAMANIA', 'Moses Mawila explores new and established artists across hip-hop, soul, rock, R&B, pop and alternative music.'),
    -- https://refugeworldwide.com/radio/jank-incorporated-24th-aug-2021 | https://refugeworldwide.com/artists/jank-inc
    ('refuge', 'Jank Incorporated', 'A wide-ranging mix of electronic music, from ambient and house to techno, IDM and breaks, with occasional hip-hop and other themed selections.'),
    -- https://refugeworldwide.com/radio/open-shades-michi-03-mar-2026 | https://refugeworldwide.com/radio/open-shades-michi-17-feb-2026
    ('refuge', 'open shades', 'A mellow selection blending contemporary classical music, ambient, dream pop, jazz and soul.'),
    -- https://refugeworldwide.com/radio/the-artists-studio-selections-virgil-b-g-taylor-and-beyond_bisetoon-18-jun-2026 | https://refugeworldwide.com/radio/beyond_bisetoon-30-sep-2026
    ('refuge', 'The Artists'' Studio Selections', 'Berlin-based artists share the music they listen to while working, discussing their selections and creative practice with host beyond_bisetoon.'),
    -- https://refugeworldwide.com/radio/ascension-on-wax-lavan-and-max-03-mar-2023 | https://refugeworldwide.com/radio/ascension-on-wax-intr0beatz-and-lavan-22-mar-2025
    ('refuge', 'Ascension on Wax', 'Soulful house and deep house rooted in 1990s American dance music, with Lavan and guests from the Ascension on Wax label and community.'),
    -- https://refugeworldwide.com/radio/the-gloveman-hour-dj-hops-16-jul-2025 | https://refugeworldwide.com/radio/the-gloveman-hour-dj-hops-18-nov-2026
    ('refuge', 'The Gloveman Hour', 'A dub-focused music show from DJ Hops.'),
    -- https://refugeworldwide.com/radio/gesine-gesine-kuehne-31-jul-2024 | https://refugeworldwide.com/artists/gesine-kuehne
    ('refuge', 'Ravers United', 'Gesine Kühne revisits the sounds and history of Berlin''s 1990s rave scene, including house and techno.'),
    -- https://refugeworldwide.com/radio/the-quiet-between-coloray-and-sada-29-sep-2026 | https://refugeworldwide.com/radio/the-quiet-between-1
    ('refuge', 'The Quiet Between', 'Coloray invites guests to share their personal listening selections, often moving between ambient, shoegaze, dream pop and electronic music.'),
    -- https://refugeworldwide.com/radio/the-dressing-room-minq-28-nov-2024 | https://refugeworldwide.com/radio/the-dressing-room-minq-and-s-t3v-20-oct-2026
    ('refuge', 'The Dressing Room', 'MINQ and guests explore ambient, experimental music, jazz and soul, along with conversations and discoveries from the local scene.'),
    -- https://refugeworldwide.com/radio/love-life-its-free-burkey-25-feb-2026 | https://refugeworldwide.com/
    ('refuge', 'Love Life It''s Free!!!!', 'A cross-genre music selection by Burkey, including electronic music, Afrobeats and reggae.'),
    -- https://refugeworldwide.com/radio/morning-drops | https://refugeworldwide.com/radio/morning-drop-myriam-20-oct-2026
    ('refuge', 'Morning Drop', 'Myriam''s gentle morning mix moves between ambient music, electro, new wave and offbeat pop.'),
    -- https://refugeworldwide.com/radio/still-on-hold-akimat-and-ecurb-12-apr-2023 | https://refugeworldwide.com/radio/still-on-hold-dance____98-and-kaputtne-11-dec-2025
    ('refuge', 'Still On Hold', 'An eclectic guest-driven mix including dub, downtempo, house, indie, alternative pop and rap.'),
    -- https://refugeworldwide.com/radio/aduno-soundsystem-modu-and-zena-09-apr-2026 | https://refugeworldwide.com/radio/aduno-soundsystem-modu-12-nov-2026
    ('refuge', 'ADUNO Soundsystem', 'A musical research and archival project exploring African and diasporic sound traditions and their connections to resistance, memory and healing.'),
    -- https://refugeworldwide.com/radio/the-busted-bongo-d-strauss-29-jun-2023 | https://refugeworldwide.com/radio/the-busted-bongo-d-strauss-31-jan-2026
    ('refuge', 'The Busted Bongo', 'D. Strauss selects music across genres, from jazz, bossa nova and funk to reggae, hip-hop and post-punk.'),
    -- https://refugeworldwide.com/radio/olins-world-summers-here-olin-25-jun-2026 | https://refugeworldwide.com/artists/olin
    ('refuge', 'Olin’s World', 'Olin''s music selections span disco, jazz, soul and funk.'),
    -- https://refugeworldwide.com/radio/soft-cells-dj-chichi-09-dec-2026 | https://refugeworldwide.com/artists/dj-chichi
    ('refuge', 'Soft Cells', 'DJ Chichi plays genre-fluid selections, including city pop, leftfield pop and pop-punk.'),
    -- https://refugeworldwide.com/artists/muriel | https://ryser.id/tracks/system-olympia-mystified
    ('refuge', 'Lyrical Bath', 'Muriel explores music across genres with particular attention to lyrics and the stories songs tell.'),
    -- https://refugeworldwide.com/radio/cultural-cadence-moehecan-aalia-dj-chichi-and-lea-czychy-09-dec-2025 | https://refugeworldwide.com/radio/cultural-cadence-with-reclaiming-the-narratives-moehecan-and-reclaiming-the
    ('refuge', 'Cultural Cadence', 'Conversations with artists and cultural organizers about music, creative communities and collective action, interwoven with diverse music selections.'),
    -- https://refugeworldwide.com/radio/all-tiller-no-filler-05-december-2026 | https://refugeworldwide.com/radio/all-tiller-no-filler-tasya-kudryk-03-oct-2026
    ('refuge', 'All Tiller No Filler', 'Tasya Kudryk plays vinyl from the late Jamie Tiller''s record collection, including experimental music, jazz, ambient, funk and new wave.'),
    -- https://refugeworldwide.com/radio/la-technovela-dj-putilla-and-mextasis-18-dec-2025 | https://refugeworldwide.com/radio/la-technovela-dj-putilla-03-dec-2026
    ('refuge', 'La Technovela', 'DJ Putilla explores Mexican music and culture, with guest conversations and selections ranging from cumbia to pop, club music and experimental sounds.'),
    -- https://refugeworldwide.com/radio/lenny-on-duty-lenny-diga-dove-bardin-02-feb-2024
    ('refuge', 'Lenny On Duty!', 'Lenny Diga presents a conversational show mixing pop culture, personal stories, humour and pop music, often with guests.'),
    -- https://refugeworldwide.com/radio/residency-double-dancer-11-feb-2025
    ('refuge', 'Residency', 'A rotating series of resident DJ sets, exploring a range of genres including house, alternative pop, experimental electronic music and bass-driven sounds.'),
    -- https://refugeworldwide.com/radio/rapreflection-tina-key-clef-and-whatafunk-01-dec-2026 | https://refugeworldwide.com/radio/rapreflection-tina-key-clef-and-shinka-selecta-04-nov-2026
    ('refuge', 'RapReflection', 'A show exploring rap and beat-making through hip-hop music, DJ selections and interviews with producers.'),
    -- https://refugeworldwide.com/radio/rhinestone-radio | https://refugeworldwide.com/radio/rhinestone-radio-camilla-rae-04-jun-2026
    ('refuge', 'Rhinestone Radio', 'Camilla Rae and guests play danceable selections including disco, house, soul, pop and lovers rock.'),
    -- https://refugeworldwide.com/radio/tidal-listening-hany-tea-and-jon-carlos-evans-17-sep-2026 | https://refugeworldwide.com/radio/tidal-listening-hany-tea-and-bint-mbareh-04-nov-2026
    ('refuge', 'Tidal Listening', 'Conversations with artists and researchers about the relationship between sound, music and bodies of water, accompanied by music from diverse traditions.'),
    -- https://refugeworldwide.com/radio/music-city-nissa-carrington-04-feb-2026 | https://refugeworldwide.com/radio/music-city-nissa-carrington-04-nov-2026
    ('refuge', 'MUSIC CITY', 'Nissa Carrington plays records from her late father''s MUSIC CITY shop, including disco, boogie, electro-funk, R&B and soul.'),
    -- https://refugeworldwide.com/radio/iridescent-nightskies-otis-mensah-17-mar-2026 | https://refugeworldwide.com/radio/iridescent-nightskies-otis-mensah-03-feb-2026
    ('refuge', 'iridescent nightskies', 'Otis Mensah presents vinyl selections and sonic poetry exploring diaspora, home, dreams and nature, including jazz, ambient and folk.'),
    -- https://refugeworldwide.com/radio/solar-narratives-george-snow-30-oct-2026 | https://refugeworldwide.com/radio/solar-narratives-george-snow-15-dec-2026
    ('refuge', 'Solar Narratives', 'George Snow and occasional guests explore music from around the world, blending jazz, hip-hop and electronic sounds.'),
    -- https://www.mixcloud.com/refugeworldwide/flight-mode-vio-prg-sam-don/ | https://ra.co/dj/vioprg/biography
    ('refuge', 'Flight Mode', 'Vio PRG explores unusual, atmospheric selections and nostalgic rave records through guest mixes and DJ sets.'),
    -- https://refugeworldwide.com/radio/united-in-feminist-resistance-hildashaus-e-v-22-sep-2026 | https://refugeworldwide.com/radio/united-in-feminist-resistance-hildashaus-e-v-06-mar-2026
    ('refuge', 'United in Feminist Resistance', 'A multilingual feminist discussion series from Hildashaus, covering migration, gender-based inequality, community solidarity and safe spaces.'),
    -- https://subtempo.com/mixes/john-loveless/ | https://ra.co/events/1938100
    ('refuge', 'Hot Concept', 'John Loveless and the Hot Concept label present DJ sets and experimental electronic music, ranging from ambient sounds to club music.'),
    -- https://refugeworldwide.com/radio/sun-over-my-head | https://refugeworldwide.com/radio/sun-over-my-head-cmba-19-jul-2025
    ('refuge', 'Sun Over My Head', 'Cmba selects nostalgic and emotionally expressive music across experimental genres, folk, indie rock, spoken word and shoegaze.'),
    -- https://refugeworldwide.com/radio/for-hella-matters-of-the-heart-emotional-labor-queen-01-dec-2026 | https://refugeworldwide.com/radio/for-hella-matters-of-the-heart-emotional-labor-queen-06-oct-2026
    ('refuge', 'for hella matters of the heart', 'A conversational show with Emotional Labor Queen exploring personal and cultural themes through astrology, literature and reflection.'),
    -- https://refugeworldwide.com/radio/soul-soothing-abiba-and-mahita-02-jun-2023 | https://refugeworldwide.com/radio/soul-soothing-abiba-06-mar-2026
    ('refuge', 'Soul Soothing', 'ABIBA selects neo-soul, R&B, jazz and blues, sometimes inviting singers and other artists to discuss their music and inspirations.'),
    -- https://refugeworldwide.com/radio/take-the-carl-train-carl-clancy-15-sep-2026 | https://refugeworldwide.com/radio/the-breakfast-show-stella-zekri-06-feb-2026
    ('refuge', 'Take the Carl Train', 'Carl Clancy explores jazz and related sounds, from trip-hop and psychedelic folk to disco and boogie.'),
    -- https://refugeworldwide.com/radio/raidar-mathis-ruffing-03-feb-2026 | https://refugeworldwide.com/radio/raidar-raiders-crew-and-dj-nortside-06-oct-2026
    ('refuge', 'RAIDAR', 'A guest-driven electronic music show exploring bass music, breaks, electro, jungle and experimental sounds.'),
    -- https://www.amuletomanuela.com/work/radioandmixes | https://refugeworldwide.com/artists/victordiscos
    ('refuge', 'Music Shrine', 'An eclectic music selection focused on emotionally resonant recordings, spanning styles and eras.'),
    -- https://refugeworldwide.com/radio/ravers-dateline-ani-innocent-02-dec-2026 | https://refugeworldwide.com/radio/ravers-dateline-ani-innocent-and-yiyi-perlyna-28-oct-2026
    ('refuge', 'Ravers Dateline', 'Ani Innocent showcases under-the-radar electronic artists, exploring styles such as jungle, dubstep and neo-perreo with guest DJs.'),
    -- https://refugeworldwide.com/radio/kopfkino-bledi-02-dec-2026
    ('refuge', 'kopfkino', 'Bledi presents ambient and experimental music.'),
    -- https://refugeworldwide.com/radio/mle-01-dec-2026
    ('refuge', 'What’s The T', 'A music show featuring downtempo, trip-hop and house selections.'),
    -- https://refugeworldwide.com/radio/ouch-collective-bblove-07-oct-2024 | https://ra.co/dj/bblove/biography
    ('refuge', 'Ouch Collective', 'A music platform highlighting women and other underrepresented artists, with selections spanning hip-hop, grime and R&B.'),
    -- https://www.rinse.fm/shows/habitat
    ('rinse', 'HABITAT', 'House music mixes from HABITAT and guest DJs.'),
    -- https://www.rinse.fm/shows/tim-garcia
    ('rinse', 'Tim Garcia', 'A selection of soul, jazz and electronic music from Tim Garcia and guests.'),
    -- https://www.rinse.fm/shows/conducta
    ('rinse', 'CONDUCTA', 'UK garage music and DJ mixes.'),
    -- https://www.rinse.fm/shows/shae
    ('rinse', 'Shae Reid', 'House music selections from Shae Reid.'),
    -- https://www.rinse.fm/shows/aur%C3%A8le
    ('rinse-france', 'Aurèle', 'Des mixes de musique club et électronique, explorant des sonorités underground et des ambiances atmosphériques.'),
    -- https://www.rinse.fm/shows/missy-da-kunt
    ('rinse-france', 'Missy Da Kunt', 'Des sélections de basse et de musiques électroniques aux influences variées.'),
    -- https://www.rinse.fm/shows/neida
    ('rinse-france', 'Neida', 'Des mixes électroniques explorant les musiques bass et la techno.'),
    -- https://www.rinse.fm/shows/restonsflex
    ('rinse-france', 'restonsflex', 'Des sélections orientées bass music et rap, mêlant différents styles de musique de club.'),
    -- https://www.rinse.fm/shows/trois-quarts-taxi-system
    ('rinse-france', 'Trois-Quarts Taxi System', 'Des mixes de bass music et de sons électroniques axés sur les rythmes et les basses.'),
    -- https://www.rinse.fm/shows/teddy-kitano
    ('rinse-france', 'Teddy Kitano', 'Des mixes mêlant jungle, drum and bass, grime, techno, footwork, ghettotech et musiques bass internationales.'),
    -- https://www.rinse.fm/shows/rythme-bris%C3%A9
    ('rinse-france', 'Rythme Brisé', 'Des mixes de musique club internationale, de bass music et d''électronique, axés sur les rythmes brisés.'),
    -- https://www.rinse.fm/shows/oh91
    ('swu', 'OH91', 'Bass music DJ selections, including bassline.'),
    -- https://www.rinse.fm/shows/rea
    ('swu', 'Rea', 'A mix of grime influences, breakbeat, UK funky and techno.'),
    -- https://www.rinse.fm/shows/pineapple-records
    ('swu', 'Pineapple Records', 'A selection of underground dance music spanning garage, breakbeat, techno and bass music.'),
    -- https://www.rinse.fm/shows/scuba
    ('swu', 'Scuba', 'Electronic dance music selected by Scuba, including techno and bass-driven sounds.'),
    -- https://www.rinse.fm/shows/scruz
    ('swu', 'Scruz', 'UK garage and other contemporary electronic dance music from Bristol producer Scruz.'),
    -- https://www.rinse.fm/shows/the-3ts
    ('swu', 'The 3T''S', 'A varied selection featuring garage, hip-hop, rap, reggae and house.'),
    -- https://www.rinse.fm/shows/syntax
    ('swu', 'SYNTAX', 'Fast, percussion-driven electronic music, including footwork, jungle, techno and hardcore.'),
    -- https://www.rinse.fm/shows/western-lore
    ('swu', 'Western Lore', 'Deep jungle and drum and bass, including breakbeat-driven sounds associated with the Western Lore label.'),
    -- https://threedradio.com/program/strange-rampage/
    ('threed', 'Strange Rampage', 'Eclectic and experimental music selected by Carlo or Shannon.'),
    -- https://threedradio.com/program/set-the-controls/
    ('threed', 'Set The Controls', 'A music programme focused on post-punk.'),
    -- https://threedradio.com/program/radioactive/
    ('threed', 'Radioactive', 'Pop music selected by Renz and Kayla.'),
    -- https://threedradio.com/program/hillbilly-helpdesk/
    ('threed', 'Hillbilly Helpdesk', 'Americana, folk, country and bluegrass selected by Lone Tony Joe.'),
    -- https://threedradio.com/program/heavy-petal/
    ('threed', 'Heavy Petal', 'A selection of bluegrass, country and folk music with Ali Oakley.'),
    -- https://threedradio.com/program/bamboo-groove/
    ('threed', 'Bamboo Groove', 'Electronic music, funk and soul from Zoe G.'),
    -- https://radio.uchile.cl/vuelve-a-escuchar/educacion-en-el-aire/
    ('uchile', 'Educación en el aire', 'Conversaciones con especialistas de la Universidad de Chile sobre investigación, educación y temas de actualidad, incluyendo asuntos sociales, jurídicos y científicos.'),
    -- https://radio.uchile.cl/2026/04/24/tiempos-que-muerden-05-01-2026/ | https://radio.uchile.cl/2026/09/22/faride-zeran-el-periodismo-tiene-un-rol-fundamental-en-la-defensa-de-la-democracia/
    ('uchile', 'Tiempos que muerden', 'Faride Zerán analiza temas de actualidad, democracia, libertad de expresión, medios de comunicación y los desafíos del periodismo.'),
    -- https://spinitron.com/WCBN/show/291033/Krayndl-s-Corner | https://wcbn.org/programming/
    ('wcbn', 'Krayndl''s Corner', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/295118/Masked-Marauder | https://wcbn.org/programming/
    ('wcbn', 'Masked Marauder', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/302266/End-of-the-Line | https://wcbn.org/programming/
    ('wcbn', 'End of the Line', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/248607/International-Metal-Show
    ('wcbn', 'International Metal Show', 'Metal from around the world, including progressive, power, thrash and melodic or technical death metal, alongside occasional hard rock.'),
    -- https://spinitron.com/WCBN/show/291778/Solid-State-Essential-Freeform | https://wcbn.org/programming/
    ('wcbn', 'Solid State (Essential Freeform)', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/254685/Monkey-Business | https://wcbn.org/programming/
    ('wcbn', 'Monkey Business', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/289131/Strawberry-Jamz | https://wcbn.org/programming/
    ('wcbn', 'Strawberry Jamz', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/248598/Suaed-Oh-Musik
    ('wcbn', 'Suaed-Oh-Musik!', 'A mix of free jazz, jazz-rock and experimental recordings.'),
    -- https://spinitron.com/WCBN/show/267194/The-Underground-Rock-and-Roll-Throwdown
    ('wcbn', 'The Underground Rock and Roll Throwdown', 'A specialty music show focused on underground rock and roll.'),
    -- https://widgets.spinitron.com/WCBN/pl/20857482/Radio-Rama-Lama-Fa-Fa-Fa
    ('wcbn', 'Radio Rama Lama Fa Fa Fa', 'Vintage New Orleans rhythm and blues, including selections from artists such as Jessie Hill, the Dixie Cups and Professor Longhair.'),
    -- https://spinitron.com/WCBN/show/291038/Vegetable-Medley
    ('wcbn', 'Vegetable Medley', 'A freeform music selection spanning several genres rather than sticking to a single style.'),
    -- https://spinitron.com/WCBN/show/282981/Over-the-Mer-Waves
    ('wcbn', 'Over the Mer-Waves', 'Freeform music accompanied by poetry and public service announcements.'),
    -- https://spinitron.com/WCBN/show/295127/Existential-Action | https://wcbn.org/programming/
    ('wcbn', 'Existential Action', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/312333/Freeform | https://wcbn.org/programming/
    ('wcbn', 'Freeform', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/248146/Freeform-from-the-bunker | https://wcbn.org/programming/
    ('wcbn', 'Freeform from the bunker', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/274772/The-Underground-Lounge-Hour
    ('wcbn', 'The Underground Lounge Hour', 'A freeform show with selections including underground hip-hop and independent rap recordings.'),
    -- https://spinitron.com/WCBN/show/248593/Crush-Collision
    ('wcbn', 'Crush Collision', 'Live electronic DJ mixes, rooted in Detroit''s electronic music culture.'),
    -- https://spinitron.com/WCBN/show/278972/Disco-very
    ('wcbn', 'Disco.very', 'Disco records from the 1970s and early 1980s.'),
    -- https://spinitron.com/WCBN/pl/23460433/Sashay-s-Shimmy-Shimmy-Ko-Ko-Bop
    ('wcbn', 'Sashay s Shimmy Shimmy Ko-Ko Bop', 'A freeform music show hosted by Sashay Delmonico, with a mix of musical styles.'),
    -- https://spinitron.com/WCBN/pl/23001846/Face-the-Music
    ('wcbn', 'Face the Music', 'Arwulf Arwulf explores historical jazz recordings, including swing and early modern jazz, often through themed or chronological playlists.'),
    -- https://spinitron.com/WCBN/show/269918/Plunge-into-Grunge
    ('wcbn', 'Plunge into Grunge', 'Alternative rock across decades, from the Seattle grunge scene to post-punk revival and beyond.'),
    -- https://spinitron.com/WCBN/show/291736/The-Living-Room | https://wcbn.org/programming/
    ('wcbn', 'The Living Room', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/303351/Waffle-House-All-Star-Hour
    ('wcbn', 'Waffle House All-Star Hour', 'An eclectic music mix inspired by the records one might find on a diner jukebox.'),
    -- https://spinitron.com/WCBN/show/269915/Onomatopoeia-Jam
    ('wcbn', 'Onomatopoeia Jam', 'A freeform show exploring sounds, words and sound-based wordplay.'),
    -- https://spinitron.com/WCBN/pl/21958765/songs-stuff?cover=1&merch=1&player=1&sharing=1
    ('wcbn', 'songs & stuff', 'A freeform music show with selections including independent rock and alternative music.'),
    -- https://spinitron.com/WCBN/show/295138/Short-Stack
    ('wcbn', 'Short Stack', 'A blend of freeform music, weather and event announcements, with occasional sound experiments.'),
    -- https://programming.weru.org/WCBN/show/248525/Gr%C3%BCvasaurus
    ('wcbn', 'Grüvasaurus', 'Mick plays a freeform mix of music without a fixed genre, with listener requests welcome.'),
    -- https://spinitron.com/WCBN/show/278958/Gnashing-with-a-G | https://wcbn.org/programming/
    ('wcbn', 'Gnashing with a G', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/253684/The-Syllabus | https://wcbn.org/programming/
    ('wcbn', 'The Syllabus', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/249746/The-Coven | https://wcbn.org/programming/
    ('wcbn', 'The Coven', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/301856/junk | https://wcbn.org/programming/
    ('wcbn', 'junk', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/264171/LOCAL-MUSIC-SHOW
    ('wcbn', 'LOCAL MUSIC SHOW', 'Music from southeastern Michigan across genres, including live studio performances by local musicians.'),
    -- https://spinitron.com/WCBN/show/248573/Beat-the-Bezoar | https://wcbn.org/programming/
    ('wcbn', 'Beat the Bezoar', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/248571/Living-Writers
    ('wcbn', 'Living Writers', 'Interviews with authors, poets, musicians and other artists about their creative work and ideas.'),
    -- https://spinitron.com/WCBN/show/248565/Jazz-Till-Whenever
    ('wcbn', 'Jazz Till Whenever', 'A specialty jazz music programme.'),
    -- https://programming.weru.org/WCBN/pl/23362658/Jazz-with-Fava-Beans-and-a-Nice-Chianti
    ('wcbn', 'Jazz with Fava Beans and a Nice Chianti', 'Jazz selections by DJ Lambchop, including recordings from the swing era and classic jazz musicians.'),
    -- https://bhs7.spinitron.com/WCBN/pl/23018837/Animal-Haus
    ('wcbn', 'Animal Haus', 'A freeform selection including folk-rock, classic rock and contemporary independent music.'),
    -- https://widgets.spinitron.com/WCBN/dj/189940/Low-Simmons
    ('wcbn', 'The Flavor Frequency', 'DJ Low Simmons mixes music from different genres and cultural traditions.'),
    -- https://spinitron.com/WCBN/show/291029/Music-Before-Mozart
    ('wcbn', 'Music Before Mozart', 'Early European classical music, from medieval chant and Renaissance polyphony to Baroque compositions.'),
    -- https://widgets.spinitron.com/WCBN/show/270799/the-cambrian-show
    ('wcbn', 'the cambrian show', 'A freeform programme with a substantial selection of music from around the world.'),
    -- https://spinitron.com/WCBN/show/248564/Now-and-Then | https://wcbn.org/programming/
    ('wcbn', 'Now and Then', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/307708/The-Collection | https://wcbn.org/programming/
    ('wcbn', 'The Collection', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/269920/The-Bughouse | https://wcbn.org/programming/
    ('wcbn', 'The Bughouse', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://widgets.spinitron.com/WCBN/
    ('wcbn', 'I''m Not a Robot', 'Rotating DJs present a freeform mix of music from a range of genres.'),
    -- https://spinitron.com/WCBN/pl/23505105/The-Zoo?sp=469043173
    ('wcbn', 'The Zoo', 'A freeform mix including classic rock, pop and funk.'),
    -- https://spinitron.com/WCBN/show/307717/the-pier | https://wcbn.org/programming/
    ('wcbn', 'the pier', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/pl/23504627/FROM-THE-VOID
    ('wcbn', 'FROM THE VOID', 'A freeform mix with selections spanning experimental electronic music, jazz-funk and other international sounds.'),
    -- https://spinitron.com/WCBN/pl/23504481/Classic-Water
    ('wcbn', 'Classic Water', 'Freeform selections including country-rock, folk-rock and alternative music.'),
    -- https://spinitron.com/WCBN/show/264320/Train-To-Skaville
    ('wcbn', 'Train To Skaville', 'A specialty programme focused on ska music.'),
    -- https://spinitron.com/WCBN/show/278965/The-Lab
    ('wcbn', 'The Lab', 'An eclectic selection of roots music, reggae, soul, folk, disco, indie and rock.'),
    -- https://spinitron.com/WCBN/pl/23503471/Two-Heads?sp=469016387
    ('wcbn', 'Two Heads', 'A freeform music show that has included contemporary and historical classical and choral selections.'),
    -- https://spinitron.com/WCBN/show/301859/TOPIC-NEUROTIC
    ('wcbn', 'TOPIC NEUROTIC', 'Music ranging from quieter folk and indie rock to electroclash, punk, alternative rock and screamo.'),
    -- https://spinitron.com/WCBN/pl/23134161/the-sophmore-slump?sp=461953613
    ('wcbn', 'the sophmore slump', 'A freeform mix including singer-songwriters, alternative rock and indie music.'),
    -- https://spinitron.com/WCBN/show/285672/Horseplay | https://wcbn.org/programming/
    ('wcbn', 'Horseplay', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/291021/45-Revolutions
    ('wcbn', '45 Revolutions', 'A rotating group of hosts plays 45 rpm vinyl singles across a wide range of musical styles.'),
    -- https://spinitron.com/WCBN/show/295122/Coaster-s-Arcade-Cabinet
    ('wcbn', 'Coaster''s Arcade Cabinet', 'Music from video games around the world, spanning the different genres represented in game soundtracks.'),
    -- https://widgets.spinitron.com/WCBN/show/285664/Every-Sound-At-Once
    ('wcbn', 'Every Sound At Once', 'Vic Business juxtaposes widely different musical genres and explores artists beyond the usual music recommendation algorithms.'),
    -- https://spinitron.com/WCBN/show/285661/The-Abstract-Truth
    ('wcbn', 'The Abstract Truth', 'A freeform vinyl-oriented selection with an interest in late-1970s recordings, dub and 45 rpm singles.'),
    -- https://spinitron.com/WCBN/pl/23204216/Bangerz-and-Mash?sp=463272918
    ('wcbn', 'Bangerz and Mash', 'A freeform show that has included trip-hop, dream pop and alternative rock.'),
    -- https://widgets.spinitron.com/WCBN/pl/23023846/AM-on-the-FM
    ('wcbn', 'AM on the FM', 'A freeform mix with selections ranging from classic pop and rock to reggae and hip-hop.'),
    -- https://widgets.spinitron.com/WCBN/pl/23023149/On-Your-Shoulder
    ('wcbn', 'On Your Shoulder', 'A freeform selection that has included classic rock and psychedelia.'),
    -- https://spinitron.com/WCBN/show/276428/the-dumpster-dive | https://wcbn.org/programming/
    ('wcbn', 'the dumpster dive', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/301858/The-Standard-Model
    ('wcbn', 'The Standard Model', 'A genre-crossing selection combining folk and rock with less familiar musical styles, occasionally organized around an artist or theme.'),
    -- https://spinitron.com/WCBN/pl/23463431/Stomping-Grounds
    ('wcbn', 'Stomping Grounds', 'A freeform music show whose playlists have included classic and contemporary hip-hop.'),
    -- https://spinitron.com/WCBN/pl/23390871/Eating-the-Whale
    ('wcbn', 'Eating the Whale', 'A freeform music show with selections including indie rock, alternative music and singer-songwriters.'),
    -- https://spinitron.com/WCBN/pl/23462917/Needle-Drop
    ('wcbn', 'Needle Drop', 'A DJ-curated freeform mix of musical styles, including vintage popular music.'),
    -- https://spinitron.com/WCBN/show/248524/Yazoo-City-Calling
    ('wcbn', 'Yazoo City Calling', 'A specialty blues show with themed selections, including recordings from the Smithsonian Folkways catalogue.'),
    -- https://spinitron.com/WCBN/show/301851/Deerfield-Beach
    ('wcbn', 'Deerfield Beach', 'Latin American music, jazz and other international sounds, with themed episodes devoted to particular places or musical traditions.'),
    -- https://spinitron.com/WCBN/show/309096/Sun-Ra-Is-ON-THE-AIR
    ('wcbn', 'Sun Ra Is ON THE AIR', 'An exploration of the recordings of jazz composer Sun Ra and his Arkestra.'),
    -- https://spinitron.com/WCBN/show/312340/Club-H | https://wcbn.org/programming/
    ('wcbn', 'Club H', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/show/295906/A-Bite-of-The-Elephant
    ('wcbn', 'A Bite of the Elephant', 'A freeform music show with Marcus.'),
    -- https://bhs7.spinitron.com/WCBN/
    ('wcbn', 'The Magnolia Hour', 'A freeform music show hosted by DJ Linneth.'),
    -- https://spinitron.com/WCBN/pl/21813427/FO-SHOW
    ('wcbn', 'FO SHOW', 'A freeform selection including experimental, psychedelic and alternative rock.'),
    -- https://spinitron.com/WCBN/show/307690/Breakfast-Jams
    ('wcbn', 'Breakfast Jams', 'An upbeat freeform mix of funk, soul, jazz, blues, rock, R&B, reggae and Afrobeat.'),
    -- https://spinitron.com/WCBN/pl/22980020/Radio-Babaluma
    ('wcbn', 'Radio Babaluma', 'A freeform programme featuring experimental music, avant-rock and progressive sounds.'),
    -- https://widgets.spinitron.com/WCBN/pl/23017730/stairway-to-heaven
    ('wcbn', 'stairway to heaven', 'A freeform music programme presented by DJ Angel.'),
    -- https://spinitron.com/WCBN/show/301813/the-bakery | https://wcbn.org/programming/
    ('wcbn', 'the bakery', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/pl/23494492/Bubble-Bath
    ('wcbn', 'Bubble Bath', 'A varied freeform mix including punk, indie music and hip-hop.'),
    -- https://spinitron.com/WCBN/show/274774/Aux-Cord-Control
    ('wcbn', 'Aux Cord Control', 'A freeform music show with a strong focus on indie rock from the 1990s onward.'),
    -- https://spinitron.com/WCBN/pl/23494008/Trainee-Jamboree
    ('wcbn', 'Trainee Jamboree', 'Music selected by trainees at WCBN, spanning styles such as rock, folk, bluegrass and blues.'),
    -- https://spinitron.com/WCBN/show/295139/particulate-matters | https://wcbn.org/programming/
    ('wcbn', 'particulate matters', 'A DJ-curated freeform music show, with selections across styles rather than a fixed genre.'),
    -- https://spinitron.com/WCBN/pl/18353099/Sounds-of-the-Subcontinent?cover=1&merch=1&player=1&sharing=1
    ('wcbn', 'Sounds of the Subcontinent', 'Music from South Asia, including Indian classical performances of ragas.'),
    -- https://spinitron.com/WCBN/show/301811/Anarchy-in-Japansuke
    ('wcbn', 'Anarchy in Japansuke', 'Independent Japanese music, including experimental, punk, psychedelic and noise-oriented underground bands.'),
    -- https://widgets.spinitron.com/WCBN/show/285675/M%C3%BAsica-Libre
    ('wcbn', 'Música Libre', 'Rotating DJs explore Latin music across styles and decades, including cumbia, reggaeton, boogaloo, jazz and baile funk.'),
    -- https://spinitron.com/WCBN/show/279589/The-Gospel-Train
    ('wcbn', 'The Gospel Train', 'Gospel music in a range of styles, from Detroit choral traditions to Jamaican pop gospel.'),
    -- https://spinitron.com/WCBN/show/253814/Tempo-Rubato
    ('wcbn', 'Tempo Rubato', 'Classical music across centuries and traditions, ranging from early vocal works to chamber music and contemporary minimalism.'),
    -- https://spinitron.com/WCBN/show/299137/VARIETY-IS-DEAD
    ('wcbn', 'VARIETY IS DEAD', 'A freeform programme devoted to musical variety and discoveries across genres, including overlooked recordings.'),
    -- https://spinitron.com/WCBN/show/248614/The-Dancehall-Reggae-Show
    ('wcbn', 'The Dancehall Reggae Show', 'A dedicated selection of dancehall reggae music.'),
    -- https://spinitron.com/WCBN/show/307709/the-n-awlins-happy-hour
    ('wcbn', 'the n''awlins happy hour', 'Music associated with New Orleans, including selections from musicians such as the Neville Brothers.'),
    -- https://spinitron.com/WCBN/show/295396/Discount-Crowns
    ('wcbn', 'Discount Crowns', 'Obscure pop recordings, including bubblegum pop and related vintage styles.'),
    -- https://spinitron.com/WCBN/show/248611/Nothin-But-the-Blues
    ('wcbn', 'Nothin'' But the Blues', 'Blues recordings presented on WCBN.'),
    -- https://spinitron.com/WCBN/pl/23006228/DJ-Ektachrome-s-Freeform-Throwdown
    ('wcbn', 'DJ Ektachrome''s Freeform Throwdown', 'A freeform music mix with Ektachrome, including rock, pop, jazz and soundtrack selections.'),
    -- https://www.wmbr.org/cgi-bin/show?eid=36602
    ('wmbr', 'Voyage of the Bagel', 'A genre-crossing music show that moves freely between musical styles.'),
    -- https://wmbr.org/WMBR_ProgramGuide.pdf#page=1 | https://www.wmbr.org/cgi-bin/show?eid=38629
    ('wmbr', 'Night Owl', 'A showcase for WMBR''s newer members and their varied musical tastes.'),
    -- https://wmbr.org/cgi-bin/show?eid=37193
    ('wmbr', 'String Theory', 'Music built around hypnotic rhythms, including krautrock, Brazilian psychedelic music and West African sounds.'),
    -- https://www.wmbr.org/cgi-bin/show?id=6898
    ('wmbr', 'The Scene', 'A British-oriented selection of psychedelic music, soul, surf, blues, rock and roll, mod and progressive rock.'),
    -- https://www.wwoz.org/programs/traditional-jazz-with-jazz-police
    ('wwoz', 'Traditional Jazz with the Jazz Police', 'Traditional jazz recordings selected by The Jazz Police.'),
    -- https://www.wwoz.org/programs/sittin-crossroad-with-big-d
    ('wwoz', 'Sittin'' at the Crossroad with Big D', 'Blues music selected by Big D.'),
    -- https://www.wwoz.org/programs/new-orleans-music-show-with-black-mold-or-bill-deturk
    ('wwoz', 'New Orleans Music Show with Black Mold or Bill DeTurk', 'A programme dedicated to the music of New Orleans, hosted by Bill DeTurk, Black Mold.'),
    -- https://www.wwoz.org/programs/blues-breakdown
    ('wwoz', 'The Blues Breakdown', 'A programme dedicated to blues recordings.'),
    -- https://www.wwoz.org/programs/jazz-jax-brewery-with-charles-burchell
    ('wwoz', 'Jazz from Jax Brewery with Charles Burchell', 'A jazz programme presented by Charles Burchell, with a focus on contemporary jazz.'),
    -- https://www.wwoz.org/programs/music-mass-distraction-with-black-mold
    ('wwoz', 'Music of Mass Distraction with Black Mold', 'A blues-focused music selection hosted by Black Mold.'),
    -- https://www.wwoz.org/programs/music-glen
    ('wwoz', 'Music in the Glen', 'Celtic music, including traditional sounds from the Celtic musical world.'),
    -- https://www.wwoz.org/programs/traditional-jazz-with-big-pete
    ('wwoz', 'Traditional Jazz with Big Pete', 'Traditional jazz recordings selected by Big Pete.'),
    -- https://www.wwoz.org/programs/new-orleans-music-show-with-dj-sparky
    ('wwoz', 'New Orleans Music Show With DJ Sparky', 'A programme dedicated to the music of New Orleans, hosted by DJ Sparky.'),
    -- https://www.wwoz.org/programs/tiene-sabor-latin-show-with-yolanda-estrada
    ('wwoz', 'Tiene Sabor (Latin Show) with Yolanda Estrada', 'Latin music selected by Yolanda Estrada.'),
    -- https://www.wwoz.org/programs/tudo-bem-brazilian-with-dean-ellis
    ('wwoz', 'Tudo Bem (Brazilian) with Dean Ellis', 'Music from Brazil, spanning Brazilian and other international sounds.'),
    -- https://www.wwoz.org/programs/world-journey-with-logan
    ('wwoz', 'World Journey with Logan', 'Music from around the world, curated by Logan.'),
    -- https://www.wwoz.org/programs/soul-power-with-soul-sister
    ('wwoz', 'Soul Power with Soul Sister', 'A music show centered on soul.'),
    -- https://www.wwoz.org/programs/awake-and-willing-with-peggy-lou
    ('wwoz', 'Awake and Willing with Peggy Lou', 'A selection of blues music hosted by Peggy Lou.'),
    -- https://www.wwoz.org/programs/blues-night-with-jamie-dellapa
    ('wwoz', 'Blues in the Night with Jamie Dell''Apa', 'Late-night blues recordings selected by Jamie Dell''Apa.'),
    -- https://www.wwoz.org/programs/gospel-show-with-lauren-mastro
    ('wwoz', 'The Gospel Show with Lauren Mastro', 'Gospel music selected by Lauren Mastro.'),
    -- https://www.wwoz.org/programs/old-time-country-and-bluegrass-with-hazel-delta-rambler
    ('wwoz', 'Old Time Country and Bluegrass with Hazel The Delta Rambler', 'Traditional country music and bluegrass with Hazel the Delta Rambler.'),
    -- https://www.wwoz.org/programs/cajun-and-zydeco-with-charles-laborde-or-jim-hobbs
    ('wwoz', 'Cajun and Zydeco with Charles Laborde or Jim Hobbs', 'The Cajun and zydeco musical traditions of Louisiana, presented by Charles Laborde or Jim Hobbs.'),
    -- https://www.wwoz.org/programs/sitting-with-elizabeth-meneray
    ('wwoz', 'Sitting In with Elizabeth Meneray', 'Contemporary jazz selected by Elizabeth Meneray.'),
    -- https://www.wwoz.org/programs/spirits-congo-square-with-baba-geno
    ('wwoz', 'Spirits of Congo Square with Baba Geno', 'Music from around the world selected by Baba Geno.'),
    -- https://www.wwoz.org/programs/deans-list-with-dean-ellis
    ('wwoz', 'The Dean''s List with Dean Ellis', 'Contemporary jazz programming with Dean Ellis.'),
    -- https://www.wwoz.org/programs/overnight-music-monday
    ('wwoz', 'Overnight Music - Monday', 'An overnight selection of contemporary jazz.'),
    -- https://www.wwoz.org/programs/traditional-jazz-with-dan-meyer
    ('wwoz', 'Traditional Jazz with Dan Meyer', 'Traditional jazz recordings selected by Dan Meyer.'),
    -- https://www.wwoz.org/programs/new-orleans-music-show-with-murf-reeves
    ('wwoz', 'New Orleans Music Show with Murf Reeves', 'A programme dedicated to the music of New Orleans, hosted by Murf Reeves.'),
    -- https://www.wwoz.org/programs/blues-eclectic-with-andrew-grafe
    ('wwoz', 'Blues Eclectic with Andrew Grafe', 'A varied selection of blues music presented by Andrew Grafe.'),
    -- https://www.wwoz.org/programs/jazz-jax-brewery-with-maryse-dejean
    ('wwoz', 'Jazz from Jax Brewery with Maryse Dejean', 'A jazz programme presented by Maryse Déjean, with a focus on contemporary jazz.'),
    -- https://www.wwoz.org/programs/r-b-with-dj-swamp-boogie
    ('wwoz', 'R & B with DJ Swamp Boogie', 'Rhythm and blues recordings selected by DJ Swamp Boogie.'),
    -- https://www.wwoz.org/programs/morning-set-with-mark-lamaire
    ('wwoz', 'The Morning Set with Mark LaMaire', 'A morning programme featuring contemporary jazz with Mark LaMaire.'),
    -- https://www.wwoz.org/programs/traditional-jazz-with-leslie-cooper
    ('wwoz', 'Traditional Jazz with Leslie Cooper', 'Traditional jazz recordings selected by Leslie Cooper.'),
    -- https://www.wwoz.org/programs/new-orleans-music-show-with-cole-williams
    ('wwoz', 'New Orleans Music Show with Cole Williams', 'A programme dedicated to the music of New Orleans, hosted by Cole Williams.'),
    -- https://www.wwoz.org/programs/soul-serenade-with-marc-stone
    ('wwoz', 'Soul Serenade with Marc Stone', 'A selection of blues and soul music curated by Marc Stone.'),
    -- https://www.wwoz.org/programs/jazz-jax-brewery-with-tr-johnson
    ('wwoz', 'Jazz from Jax Brewery with T.R. Johnson', 'A jazz programme presented by T.R. Johnson, with a focus on contemporary jazz.'),
    -- https://www.wwoz.org/programs/50s-rb-with-neil-pellegrin
    ('wwoz', '50s R&B with Neil Pellegrin', 'Rhythm and blues recordings from the 1950s, selected by Neil Pellegrin.'),
    -- https://www.wwoz.org/programs/morning-set-with-breaux-bridges
    ('wwoz', 'The Morning Set with Breaux Bridges', 'A morning contemporary jazz programme with Breaux Bridges.'),
    -- https://www.wwoz.org/programs/traditional-jazz-with-tom-saunders
    ('wwoz', 'Traditional Jazz with Tom Saunders', 'Traditional jazz recordings selected by Tom Saunders.'),
    -- https://www.wwoz.org/programs/new-orleans-music-show-with-missy-bowen
    ('wwoz', 'New Orleans Music Show with Missy Bowen', 'A programme dedicated to the music of New Orleans, hosted by Missy Bowen.'),
    -- https://www.wwoz.org/programs/jazz-jax-brewery-with-al-colon
    ('wwoz', 'Jazz from Jax Brewery with Al Colón', 'A jazz programme presented by Al Colón, with a focus on contemporary jazz.'),
    -- https://www.wwoz.org/programs/kitchen-sink-with-aj-rodrigue-aa-and-fox-duhon
    ('wwoz', 'Kitchen Sink with A.J. Rodrigue, A.A., and Fox Duhon', 'A blues-oriented mix with rotating hosts A.J. Rodrigue, A.A. and Fox Duhon.'),
    -- https://www.wwoz.org/programs/traditional-jazz-with-sally-young
    ('wwoz', 'Traditional Jazz with Sally Young', 'Traditional jazz recordings selected by Sally Young.'),
    -- https://www.wwoz.org/programs/new-orleans-music-show-with-michael-dominici
    ('wwoz', 'New Orleans Music Show with Michael Dominici', 'A programme dedicated to the music of New Orleans, hosted by Michael Dominici.'),
    -- https://www.wwoz.org/programs/blues-with-dj-giant
    ('wwoz', 'Blues with DJ Giant', 'A blues music selection hosted by DJ Giant.'),
    -- https://www.wwoz.org/programs/rb-with-your-cousin-dimitri
    ('wwoz', 'R&B with Your Cousin Dimitri', 'Rhythm and blues and blues selections presented by Your Cousin Dimitri.');

START TRANSACTION;
UPDATE shows AS s
JOIN researched_ai_descriptions AS r
  ON s.source = r.source AND s.showName = r.showName
SET s.ai_desc = r.ai_desc
WHERE NULLIF(TRIM(s.`desc`), '') IS NULL
  AND NULLIF(TRIM(s.ai_desc), '') IS NULL
  AND (
      NULLIF(TRIM(s.ext_link), '') IS NULL
      OR TRIM(s.ext_link) = TRIM(s.internal_link)
  );
SELECT ROW_COUNT() AS ai_descriptions_written;
COMMIT;
DROP TEMPORARY TABLE researched_ai_descriptions;
