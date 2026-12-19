-- AI summaries for shows with existing scraped descriptions (2026-12-18 export).
-- Summaries and newly identified external websites are separate from the original scraped descriptions.
-- Source URLs in comments substantiate researched information, not necessarily ext_links.
-- Safe to rerun: existing AI descriptions and external links are never overwritten.
-- Match the original show ID, source and slug to avoid updating an unrelated record.
-- Export records: 1964; reviewed: 1964; summaries: 1955; external links: 93.
-- Unprocessed records: 0; reviewed but insufficient evidence for summary: 9.
-- Unresolved ID | station | show name:
-- 38669 | cfru | NOSFERATU!
-- 1113354 | cfru | The Working Week
-- 1142455 | cfru | Jazzify
-- 1476852 | cfru | Willow Pathways
-- 1565587 | cfru | The Witching Hour
-- 1605065 | cfru | Transnational Sound Waves
-- 1639227 | cjlo | Sippin\' On Sound | https://le-radar.ca/en/radios/cjlo/
-- 1642143 | kzsu | THE KNUCKLEHEAD SHOW | https://kzsu.stanford.edu/showplayer/
-- 1666648 | kzsu | Sorry to bother you | https://kzsulive.stanford.edu/schedule/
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

DROP TEMPORARY TABLE IF EXISTS described_show_summaries;
CREATE TEMPORARY TABLE described_show_summaries (
    id INT UNSIGNED NOT NULL PRIMARY KEY,
    source VARCHAR(40) NOT NULL,
    slug VARCHAR(300) NOT NULL,
    ai_desc VARCHAR(1000) DEFAULT NULL,
    ext_link VARCHAR(250) DEFAULT NULL
) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;

INSERT INTO described_show_summaries (id, source, slug, ai_desc, ext_link) VALUES
    -- Morning Soul Shake-Up! | existing export description
    (78, 'cfru', 'cfru-morning-soul-shake-up', 'An upbeat mix of vintage soul, R&B and funk, with rare records and a lively groove.', NULL),
    -- Breezy Breakfast Radio | existing export description
    (79, 'cfru', 'cfru-breezy-breakfast-radio', 'Recorded community conversations about issues affecting Guelph and the surrounding area, with an emphasis on raising awareness and exchanging perspectives.', NULL),
    -- CFRU Playlist | existing export description
    (80, 'cfru', 'cfru-cfru-playlist', 'A varied selection from CFRU''s new music library, sometimes accompanied by older recordings from the station''s archives.', NULL),
    -- The Sentinel’s Marvellous Kaleidoscope | existing export description
    (81, 'cfru', 'cfru-the-sentinels-marvellous-kaleidoscope', 'An adventurous musical journey through progressive, fusion and alternative sounds, mixing familiar styles with unusual discoveries.', NULL),
    -- Big Sis Radio | existing export description
    (82, 'cfru', 'cfru-big-sis-radio', 'A lively, friendly indie rock show showcasing emerging bands and fresh releases.', NULL),
    -- to know the land | existing export description
    (83, 'cfru', 'cfru-to-know-the-land', 'Conversations about people’s relationships with the land, featuring species profiles, interviews with authors, land-based knowledge and ecological perspectives.', NULL),
    -- Blues Around the Block | existing export description
    (84, 'cfru', 'cfru-blues-around-the-block', 'A blues-focused mix spanning acoustic and folk-oriented recordings to energetic electric blues and blues rock, with occasional explorations beyond the genre.', NULL),
    -- Ripcord Radio | existing export description
    (85, 'cfru', 'cfru-ripcord-radio', 'Loud, fast and unconventional underground punk, ranging from older records to contemporary bands.', NULL),
    -- The Deep House Project | existing export description
    (86, 'cfru', 'cfru-the-deep-house-project', 'An exploration of early deep house and its influence on modern club music, pairing classic dance records with newer tracks and highlighting Canadian contributions.', NULL),
    -- Back in the USSR | existing export description
    (87, 'cfru', 'cfru-back-in-the-ussr', 'Music and cultural history from the former communist bloc alongside politically rebellious music from across the world.', NULL),
    -- Terrible Horrible Breakfast | existing export description
    (89, 'cfru', 'cfru-terrible-horrible-breakfast', 'An eclectic breakfast show devoted to unusual, loud, dark and strange music rather than conventional morning-radio fare.', NULL),
    -- Bridging the Social Distance | existing export description
    (90, 'cfru', 'cfru-bridging-the-social-distance', 'Interviews with Guelph residents and people from around the world, exploring diverse experiences and perspectives in the aftermath of the COVID-19 pandemic.', NULL),
    -- Ear Candy | existing export description
    (92, 'cfru', 'cfru-ear-candy', 'A wide-ranging mix of newer and older music that highlights emerging artists from Canada and abroad.', NULL),
    -- Melonaut Radio | existing export description
    (93, 'cfru', 'cfru-melonaut-radio', 'An adventurous progressive-music show combining genre-crossing selections, including darkwave and dark ambient, with audio drama, storytelling and interviews.', NULL),
    -- Let’s Get Lost | existing export description
    (94, 'cfru', 'cfru-lets-get-lost', 'A jazz-centered exploration of other musical traditions, including styles that influenced jazz and those shaped by it.', NULL),
    -- Humanoid Radio | existing export description
    (95, 'cfru', 'cfru-humanoid-radio', 'Experimental, electronic, ambient and international music blended into sound collages with spoken-word elements.', NULL),
    -- Cyber Lich’s Gothic Castle | existing export description
    (96, 'cfru', 'cfru-cyber-lichs-gothic-castle', 'A dark and atmospheric electronic music show featuring darksynth, dark ambient, dungeon synth and other eerie sounds.', NULL),
    -- Wild Combination | existing export description
    (97, 'cfru', 'cfru-wild-combination', 'An eclectic, late-night mix of unusual and beautiful sounds, chosen to encourage attentive listening and discovery.', NULL),
    -- The Stillness & The Dancing | existing export description
    (99, 'cfru', 'cfru-the-stillness-the-dancing', 'A calm, reflective blend of ambient, drone, electronic, neoclassical and post-rock music.', NULL),
    -- We Know Some Stuff + CFRU playlist | existing export description
    (100, 'cfru', 'cfru-we-know-some-stuff-cfru-playlist', 'Graduate students discuss the science behind everyday questions in an informal, entertaining and accessible conversational format.', NULL),
    -- Seems Like Old Times | existing export description
    (101, 'cfru', 'cfru-seems-like-old-times', 'Music and vintage radio programmes from the 1930s through the 1950s, accompanied by commentary and historical information.', NULL),
    -- End Credits | https://endcreditsradioshow.com/about/
    (102, 'cfru', 'cfru-end-credits', 'An informal film discussion show from Guelph featuring movie and television news, debate and in-depth reviews of recent releases.', 'https://endcreditsradioshow.com/'),
    -- Keep Your Metres | existing export description
    (103, 'cfru', 'cfru-keep-your-metres', 'A fill-in music programme showcasing new Canadian recordings.', NULL),
    -- New Frontiers | existing export description
    (104, 'cfru', 'cfru-new-frontiers', 'Adventurous avant-garde jazz and creative music, with an emphasis on exploring unconventional sounds.', NULL),
    -- B Siide Radio | existing export description
    (105, 'cfru', 'cfru-b-siide-radio', 'Hip-hop and R&B, particularly emerging Canadian artists.', NULL),
    -- Trail Mix | existing export description
    (106, 'cfru', 'cfru-trail-mix', 'A varied music mix spanning rock, folk, jazz and country.', NULL),
    -- Wind-Down | existing export description
    (108, 'cfru', 'cfru-wind-down', 'A nighttime music mix that begins with energetic beats and gradually moves towards dreamier, more relaxed sounds.', NULL),
    -- Radia | https://radia.fm/about/
    (109, 'cfru', 'cfru-radia', 'Experimental radio art contributed by independent stations worldwide, ranging from soundscapes and audio performances to creative documentary and spoken-word works.', 'https://radia.fm/'),
    -- Tales from the Bridge | https://podcasts.apple.com/ca/podcast/tales-from-the-bridge/id1570902818 | https://www.cfru.ca/shows/
    (111, 'cfru', 'cfru-tales-from-the-bridge', 'An enthusiastic science-fiction discussion podcast featuring conversations with writers and filmmakers, reviews of books, films and television, and explorations of speculative scientific ideas.', 'https://talesfromthebridge.com/'),
    -- FoodFarm Talk | existing export description
    (112, 'cfru', 'cfru-foodfarm-talk', 'A food and agriculture talk show exploring research, farming, food production and the people behind the food system, with a particular focus on Guelph''s food community.', NULL),
    -- Android’s Dungeon | existing export description
    (113, 'cfru', 'cfru-androids-dungeon', 'Conversations about board games and video games, their design, creators, mechanics and surrounding gaming culture.', NULL),
    -- Listen Up | existing export episode AI descriptions (multiple broadcasts)
    (114, 'cfru', 'cfru-listen-up', 'New releases and independent music, with an emphasis on indie artists and selections spanning rock and punk.', NULL),
    -- RadiOPIRG | existing export description
    (115, 'cfru', 'cfru-radiopirg', 'Community-oriented spoken word, interviews, recorded talks and music exploring social and environmental justice issues and local organizing.', NULL),
    -- T.K.O. | existing export description
    (116, 'cfru', 'cfru-t-k-o', 'An energetic combat-sports discussion show analyzing mixed martial arts fights, athletes and current developments.', NULL),
    -- Café International | existing export description
    (117, 'cfru', 'cfru-cafe-international', 'Interviews with musicians from around the world exploring folk music, its history and diverse musical traditions.', NULL),
    -- Open Sources Guelph | https://opensourcesguelph.com/
    (118, 'cfru', 'cfru-open-sources-guelph', 'A Guelph-based alternative news and current affairs programme, featuring political analysis, news, interviews and discussion of both major headlines and overlooked issues.', 'https://opensourcesguelph.com/'),
    -- The Crooked Beat | existing export description
    (120, 'cfru', 'cfru-the-crooked-beat', 'A long-running reggae archive show featuring Nicky Dread''s selections of reggae, dancehall, ska and rocksteady across eras and regions.', NULL),
    -- Sundowner | existing export description
    (121, 'cfru', 'cfru-sundowner', 'A reflective music mix of old favourites, newer releases and unexpected selections, with a relaxed, daydreaming atmosphere.', NULL),
    -- Forever Deaf | existing export description
    (122, 'cfru', 'cfru-forever-deaf', 'An energetic heavy-music show spanning extreme metal, hardcore, punk, hard rock and some progressive music.', NULL),
    -- Thanks for Listening :) | existing export description
    (123, 'cfru', 'cfru-thanks-for-listening', 'A friendly mix of new and older tracks across genres, with commentary on interesting events in the Guelph area.', NULL),
    -- Planet Groove | existing export description
    (124, 'cfru', 'cfru-planet-groove', 'A historical exploration of underground rock, R&B, punk and related sounds.', NULL),
    -- Power Up! with Electrified Voltage | existing export description
    (125, 'cfru', 'cfru-power-up-with-electrified-voltage', 'A music show exploring underground rock and roll from around the world.', NULL),
    -- Viejoteca | existing export description
    (126, 'cfru', 'cfru-viejoteca', 'A salsa-focused mix of classic recordings alongside contemporary performers, with a lively dance-oriented sound.', NULL),
    -- LiYghTE FM | https://www.cfru.ca/shows/ | https://ca.linkedin.com/in/drew-dickson-3bb91680
    (127, 'cfru', 'cfru-liyghte-fm', 'A lighthearted music show with playful, irreverent presentation and a selection of what the host calls light hits.', NULL),
    -- Walkuman Style | existing export description
    (128, 'cfru', 'cfru-walkuman-style', 'Continuous DJ mixes of underground and alternative hip-hop, including boom bap, old-school and lo-fi sounds, with guest mixes.', NULL),
    -- Alegria Latina | https://www.backstage.com/u/manginho/media/
    (130, 'cfru', 'cfru-alegria-latina', 'A Spanish-language radio programme hosted by Guelph-based community programmer Mango.', NULL),
    -- Global Rare Grooves | existing export description
    (132, 'cfru', 'cfru-global-rare-grooves', 'A dance-oriented selection of vintage and contemporary global grooves, drawing on jazz, funk and disco from around the world and featuring Canadian artists.', NULL),
    -- The Illest | existing export description
    (133, 'cfru', 'cfru-the-illest', 'A mix of 1990s and contemporary hip-hop, exploring regional scenes in the United States and influential artists in the genre''s history.', NULL),
    -- Folk Roots Radio | existing export description
    (135, 'cfru', 'cfru-folk-roots-radio', 'A relaxed blend of folk, roots music, country and blues, with opportunities to hear musicians playing live in the studio.', NULL),
    -- A Dog’s Breakfast | existing export description
    (136, 'cfru', 'cfru-a-dogs-breakfast', 'Music from around the world alongside Canadian artists working in global musical traditions.', NULL),
    -- Navrang Guelph | existing export description
    (137, 'cfru', 'cfru-navrang-guelph', 'Community news, conversation and music in Punjabi and Hindi.', NULL),
    -- Sound Magic | existing export description
    (138, 'cfru', 'cfru-sound-magic', 'A survey of recent concert and art-music recordings, highlighting unusual works and overlooked composers from across history.', NULL),
    -- Bel Araby with CAWA | existing export description
    (139, 'cfru', 'cfru-bel-araby-with-cawa', 'Arabic-language music selected by the Canadian Arab Women''s Association, with a warm connection to cultural roots.', NULL),
    -- Caribbean Anthology | existing export description
    (140, 'cfru', 'cfru-caribbean-anthology', 'A journey through Caribbean and West Indian music spanning older recordings and contemporary sounds.', NULL),
    -- Alternativa Latinoamericana | existing export description
    (141, 'cfru', 'cfru-alternativa-latinoamericana', 'Spanish-language conversations about Latin American literature, news, social and political issues, and the experiences of Latin American communities in Canada.', NULL),
    -- Tiempo de Mujeres | existing export description
    (142, 'cfru', 'cfru-tiempo-de-mujeres', 'A women-led talk show focused on women''s issues.', NULL),
    -- Mach Vibe Radio | existing export description
    (143, 'cfru', 'cfru-mach-vibe-radio', 'A mix of Canadian independent and local hip-hop, R&B and reggae artists.', NULL),
    -- The Underground | existing export description
    (144, 'cfru', 'cfru-the-underground', 'Underground beats selected by DJ Vulgar and Oddie O''Phyle, aimed at a lively weekend listening experience.', NULL),
    -- Visions fugitives | existing export description
    (145, 'cfru', 'cfru-visions-fugitives', 'A music show exploring classical and contemporary classical compositions.', NULL),
    -- The Kookoo Bananas Variety Hour | existing export description
    (146, 'cfru', 'cfru-the-kookoo-bananas-variety-hour', 'A playful, family-friendly variety show featuring children''s records, unusual pop-culture recordings and novelty songs.', NULL),
    -- One Turntable and a Microphone | existing export description
    (147, 'cfru', 'cfru-one-turntable-and-a-microphone', 'A record-focused show exploring vinyl playback, the history of turntables and the process of making albums, often taking a closer look at one recording per episode.', NULL),
    -- Clan Na Gael | existing export description
    (148, 'cfru', 'cfru-clan-na-gael', 'Celtic and folk music from around the world, including Ireland, Scotland, Wales, Brittany and North America, with an emphasis on Canadian and local performers.', NULL),
    -- La Buena Onda | existing export description
    (149, 'cfru', 'cfru-la-buena-onda', 'A lively mix of Latin American music spanning reggaeton, pop, rock, salsa, bachata, merengue and cumbia.', NULL),
    -- Zombie Jamboree | existing export description
    (150, 'cfru', 'cfru-zombie-jamboree', 'A cross-genre international dance music mix with a darker, adventurous edge.', NULL),
    -- Through the Looking Glass | https://www.cfru.ca/shows/through-the-looking-glass/
    (152, 'cfru', 'cfru-through-the-looking-glass', 'An exploratory music show with a curious, discovery-oriented approach; the station does not specify a particular genre.', NULL),
    -- Backtracks | existing export description
    (153, 'cfru', 'cfru-backtracks', 'A crate-digging show featuring obscure records, rarities and B-sides from the 1960s and 1970s.', NULL),
    -- This Night Wounds Time | existing export description
    (154, 'cfru', 'cfru-this-night-wounds-time', 'An adventurous programme of avant-garde jazz and experimental music, sometimes organized around geographical themes.', NULL),
    -- Dr Mouth’s Rock and Roll Lunch Party | existing export description
    (155, 'ciut', 'ciut-dr-mouths-rock-and-roll-lunch-party', 'A high-energy rock-and-roll show digging into overlooked recordings from the 1940s onward, with a theatrical presenting style.', NULL),
    -- Pot Pourri | existing export description
    (156, 'ciut', 'ciut-pot-pourri', 'A French-language arts and current affairs show exploring local creativity and interviewing artists and community voices, with discussion of politics, immigration, equity, human rights and international issues.', NULL),
    -- 33-45-78 | existing export description
    (157, 'ciut', 'ciut-33-45-78', 'A vinyl-only music programme drawing on an extensive personal collection, with a foundation in rock and an openness to many other genres.', NULL),
    -- The Radical Reverend | existing export description
    (158, 'ciut', 'ciut-the-radical-reverend', 'A progressive discussion show examining religion, faith and politics, with commentary on LGBTQ+ rights, social justice and the relationship between faith communities and public life.', NULL),
    -- Career Buzz | https://www.careercycles.com/career-buzz-podcast/
    (159, 'ciut', 'ciut-career-buzz', 'Informative conversations about career paths, career development, innovation, business and the future of work, combining personal stories with practical professional insights.', 'https://www.careercycles.com/career-buzz-podcast/'),
    -- Viento Sur | existing export description
    (161, 'ciut', 'ciut-viento-sur', 'A music programme exploring the diverse musical traditions of Bolivia.', NULL),
    -- Gospel Music Machine | existing export description
    (162, 'ciut', 'ciut-gospel-music-machine', 'Gospel and Christian music across styles, alongside interviews, current affairs and news from the local and international gospel scene.', NULL),
    -- CIUT Critics Circle | existing export description
    (163, 'ciut', 'ciut-ciut-critics-circle', 'Conversations and criticism covering the arts and politics, including regular film and theatre reviews.', NULL),
    -- Beyond the Headlines | existing export description
    (164, 'ciut', 'ciut-beyond-the-headlines', 'A current affairs programme produced by public policy students, offering accessible, in-depth discussions with experts on public policy and global affairs.', NULL),
    -- Funky Fridays | existing export description
    (167, 'ciut', 'ciut-funky-fridays', 'A lively mix of eight decades of funk, with a touch of soul.', NULL),
    -- Drill Squad | https://ciut.fm/drillsquad/
    (168, 'ciut', 'ciut-drill-squad', 'A lively DJ mixshow celebrating hip-hop, related musical styles and the traditions and culture of DJing.', NULL),
    -- Indigenous Waves | https://ciut.fm/indigenouswaves/ | https://indigenouswaves.podbean.com/
    (169, 'ciut', 'ciut-indigenous-waves', 'An Indigenous-led programme highlighting Indigenous musicians across styles, with playlists that engage with Indigenous identity, culture and political issues.', 'https://indigenouswaves.podbean.com/'),
    -- Ruby Slippers | existing export description
    (170, 'ciut', 'ciut-ruby-slippers', 'A music-focused radio show featuring a broad selection of artists, both established and emerging, from local and international scenes.', NULL),
    -- Second To the Right | existing export description
    (171, 'ciut', 'ciut-second-to-the-right', 'An eclectic late-night blend of music, poetry and surprises, presented with wit and an openness to listener requests.', NULL),
    -- Global Rhythms | existing export description
    (174, 'ciut', 'ciut-global-rhythms', 'Music from across the world, highlighting underrepresented sounds, musicians and vocal traditions.', NULL),
    -- No Man’s Land | existing export description
    (175, 'ciut', 'ciut-no-mans-land', 'Seamlessly mixed global fusion music that crosses genre and cultural boundaries, with a focus on musical discovery.', NULL),
    -- The Prophecy | existing export description
    (177, 'ciut', 'ciut-the-prophecy', 'A drum-and-bass programme rooted in Toronto''s DJ and electronic music scene, with a rotating cast of presenters and MCs.', NULL),
    -- EqualizingXDistort | existing export description
    (178, 'ciut', 'ciut-equalizingxdistort', 'Underground hardcore punk, with features on artists and scenes as well as a regular spotlight on demos.', NULL),
    -- Groove Concept Radio | existing export description
    (179, 'ciut', 'ciut-groove-concept-radio', 'Jazz, R&B, soul, hip-hop and experimental sounds, selected for their groove and meaningful lyrical content.', NULL),
    -- Howl | existing export description
    (180, 'ciut', 'ciut-howl', 'A literary and creative-arts interview show featuring authors, poets, scriptwriters and songwriters.', NULL),
    -- Reggae Riddims | existing export description
    (181, 'ciut', 'ciut-reggae-riddims', 'A reggae music programme.', NULL),
    -- No Beat Radio | existing export description
    (182, 'ciut', 'ciut-no-beat-radio', 'An exploratory mix of new music and overlooked classics from Toronto and beyond, spanning electronica, folk, free jazz, hip-hop, punk and experimental sounds, with occasional guests and performances.', NULL),
    -- What Is Hip? | existing export description
    (183, 'ciut', 'ciut-what-is-hip', 'Jazz, Latin jazz, jazz-funk and fusion followed by a lounge-oriented DJ mix.', NULL),
    -- Six Degrees | existing export description
    (184, 'ciut', 'ciut-six-degrees', 'Hidden gems and underground hip-hop, dub, grime, soul and R&B from around the world, plus interviews with emerging local artists and music industry contributors.', NULL),
    -- A to Z Blues | existing export description
    (185, 'ciut', 'ciut-a-to-z-blues', 'A blues show rediscovering overlooked historical artists and placing their music alongside contemporary performers.', NULL),
    -- Higher Ground | existing export description
    (186, 'ciut', 'ciut-higher-ground', 'A smoothly mixed, danceable selection of funk, soul, Latin music, house, hip-hop, Brazilian samba, disco and Afrobeat.', NULL),
    -- Dreaming In Stereo | existing export description
    (187, 'ciut', 'ciut-dreaming-in-stereo', 'A mix of new indie, rock, folk and electronic releases, highlighting local and international artists along with music news.', NULL),
    -- Masterplan | existing export description
    (188, 'ciut', 'ciut-masterplan', 'A community-run hip-hop programme rooted in the Canadian scene, with an emphasis on music, DJ culture and supporting younger artists.', NULL),
    -- Vinyl From the Crypt | existing export description
    (189, 'ciut', 'ciut-vinyl-from-the-crypt', 'A listener-led vinyl programme in which guests share music from their own record collections, with an emphasis on audiophile listening.', NULL),
    -- Frisson Radio | existing export description
    (191, 'ciut', 'ciut-frisson-radio', 'A music curation show highlighting emotionally stirring sounds and providing a platform for Canadian artists, producers and DJs.', NULL),
    -- Veritable Infusion | existing export description
    (192, 'ciut', 'ciut-veritable-infusion', 'An international, genre-crossing music party spanning vintage country, blues, psychedelia, soul, funk and reggae, with themed selections and irreverent commentary.', NULL),
    -- Classical Underground | existing export description
    (193, 'ciut', 'ciut-classical-underground', 'An accessible classical music show exploring rare compositions, with stories and cultural context for listeners of all backgrounds.', NULL),
    -- Radio Boogie | existing export description
    (194, 'ciut', 'ciut-radio-boogie', 'A showcase for bluegrass and old-time music, exploring their continuing relevance as living folk traditions.', NULL),
    -- Dementia 13 | existing export description
    (195, 'ciut', 'ciut-dementia-13', 'Rare recordings from the psychedelic era, spanning early progressive rock, acid rock, sunshine pop, garage, beat and freak folk.', NULL),
    -- Across the Universe | existing export description
    (196, 'ciut', 'ciut-across-the-universe', 'A broad, flowing musical journey interspersed with human-interest conversation and occasional philosophical reflections.', NULL),
    -- Phil’s Inn | https://thevarsity.ca/2026/01/18/dont-let-torontos-sound-become-static/
    (197, 'ciut', 'ciut-phils-inn', 'A welcoming, request-friendly show connecting varied recordings by a theme, from folk and big-band jazz to surf rock.', NULL),
    -- Ultra Latino | existing export description
    (198, 'ciut', 'ciut-ultra-latino', 'New and classic Latin music across eras.', NULL),
    -- The Lovecast | https://www.mixcloud.com/daveorama/
    (199, 'ciut', 'ciut-the-lovecast', 'A genre-hopping global music mix ranging from roots and blues to electronics, orchestral experimentation, dub, Latin soul and Afrocentric grooves.', 'https://www.mixcloud.com/daveorama/'),
    -- Karibuni | existing export description
    (200, 'ciut', 'ciut-karibuni', 'A celebration of music and cultures from across the African continent.', NULL),
    -- The More the Merrier | existing export description
    (201, 'ciut', 'ciut-the-more-the-merrier', 'Arts coverage focused on film, theatre and other creative work, with a broad, accessible cultural perspective.', NULL),
    -- The Bill King Show | existing export description
    (203, 'ciut', 'ciut-the-bill-king-show', 'A magazine-style show mixing new music, interviews with newsmakers, cultural developments and historical reflections, with a humorous and forward-looking tone.', NULL),
    -- Meditation-Relaxation-Chill | existing export description
    (204, 'ciut', 'ciut-meditation-relaxation-chill', 'A calm selection of meditative, relaxing and chill sounds.', NULL),
    -- Music At High Noon | existing export description
    (205, 'ciut', 'ciut-music-at-high-noon', 'An open-format music show ranging from rock and blues to jazz, funk, soul and reggae.', NULL),
    -- The Minx Sessions | existing export description
    (206, 'ciut', 'ciut-the-minx-sessions', 'A dance-oriented music appreciation show with abstract jazz, electronic music, techno, deep house, soul and funk, old and new.', NULL),
    -- Turn Out Radio | existing export description
    (209, 'ciut', 'ciut-turn-out-radio', 'A dance-focused talk show featuring interviews, current news, performance highlights, history, dance health and stories from on and off stage.', NULL),
    -- Slipmat and Friends | existing export description
    (211, 'ciut', 'ciut-slipmat-and-friends', 'An eclectic music show with the unlikely combination of jazz and heavy metal.', NULL),
    -- Soundtracks For the Alpha State | existing export description
    (212, 'ciut', 'ciut-soundtracks-for-the-alpha-state', 'Indie music with sardonic host commentary and a campy, offbeat sensibility.', NULL),
    -- Raw | existing export description
    (216, 'ciut', 'ciut-raw', 'A vinyl-only selection of rare grooves, dusty gems and sample-worthy recordings from across the world.', NULL),
    -- Moondog’s Ballroom | existing export description
    (217, 'ciut', 'ciut-moondogs-ballroom', 'An energetic, roots-to-present rock and roll mix spanning punk, rockabilly, surf, garage, psychedelia, country, blues, swing, doo-wop, soul and gospel.', NULL),
    -- The Taylor Report | existing export description
    (218, 'ciut', 'ciut-the-taylor-report', 'Interviews and analysis of war, peace, resistance and related current affairs from alternative perspectives.', NULL),
    -- Electric Sense | existing export description
    (219, 'ciut', 'ciut-electric-sense', 'An adventurous mix of electronic, experimental and improvised music, modern orchestral and chamber composition and sound poetry, with an emphasis on recent independent works.', NULL),
    -- Calling All Blues | existing export description
    (247, 'ciut', 'ciut-calling-all-blues', 'A rich exploration of classic and contemporary blues, from solo acoustic recordings to electric bands, alongside roots, soul, R&B, jazz, gospel and funk with contextual commentary.', NULL),
    -- Psychedelic/Stoner Rock Extravaganza | existing export description
    (257, 'ciut', 'ciut-psychedelic-stoner-rock-extravaganza', 'An uninterrupted mix of recent and modern psychedelic and stoner rock.', NULL),
    -- Tracks From Abroad | existing export description
    (280, 'ciut', 'ciut-tracks-from-abroad', 'International music and interviews with students, professors and local artists, exploring Toronto''s multicultural experiences and perspectives.', NULL),
    -- The Next Stop | existing export description
    (289, 'ciut', 'ciut-the-next-stop', 'A themed late-night journey across music styles and regions, from hip-hop and space-age pop to desert blues, cumbia, folk and ambient sound.', NULL),
    -- The Cool Side of the Pillow | existing export description
    (292, 'ciut', 'ciut-the-cool-side-of-the-pillow', 'A relaxing blend of chill, ambient and uplifting sounds.', NULL),
    -- The Third Face | existing export description
    (296, 'ciut', 'ciut-the-third-face', 'A discovery-oriented music show focusing on new tracks and fresh musical finds.', NULL),
    -- Parallel Careers | existing export description
    (1163, 'cfru', 'cfru-parallel-careers', 'Canadian writers share practical insights into creative writing, literary craft and teaching, drawing on their experiences in the classroom and at the desk.', NULL),
    -- Hong Kong Student Radio Association | existing export description
    (1321, 'cfru', 'cfru-hong-kong-student-radio-association', 'Bilingual community news, interviews and discussions in Cantonese and English from the Hong Kong Student Radio Association.', NULL),
    -- Beautiful Druid | existing export description
    (1344, 'cfru', 'cfru-beautiful-druid', 'A contemplative, gentle mix of poetry, philosophical reflections and less familiar singer-songwriter, jazz, classical and folk recordings.', NULL),
    -- Democracy Now | existing export description
    (1437, 'cfru', 'cfru-democracy-now', 'Independent daily news and current affairs reporting, interviews and analysis hosted by Amy Goodman and Juan González.', NULL),
    -- Worst Responders | existing export description
    (1438, 'cfru', 'cfru-worst-responders', 'Two stand-up comedians give humorous, irreverent advice and debate messy relationship, workplace and everyday dilemmas drawn from social media.', NULL),
    -- Rainbow Country | existing export description
    (1447, 'cfru', 'cfru-rainbow-country', 'Music and interviews featuring LGBTQ+ voices, guided by presenter Mark Tara.', NULL),
    -- What Do You Know? | existing export description
    (1451, 'cfru', 'cfru-what-do-you-know', 'Long-form interviews led by Gaon, with time to explore each guest''s perspectives in depth.', NULL),
    -- Silver Screen Dream Machine | existing export description
    (1453, 'cfru', 'cfru-silver-screen-dream-machine', 'Conversations about cinema and independent filmmaking, with local interviews, movie reviews and information about screenings in Guelph.', NULL),
    -- Down the Rabbit Hole | existing export description
    (1455, 'cfru', 'cfru-down-the-rabbit-hole', 'A musical deep dive into an artist''s influences, collaborations, related performers and the interconnected paths that shape their sound.', NULL),
    -- Gryphon And Special Olympics Sports Show | existing export description
    (1464, 'cfru', 'cfru-gryphon-and-special-olympics-sports-show', 'An informal celebration of sports, including Gryphon and Special Olympics coverage, alongside music across eras and styles and new Canadian releases.', NULL),
    -- Industry Tactics | existing export description
    (1491, 'cfru', 'cfru-industry-tactics', 'Friendly Rich interviews unconventional musicians and explores the experiences of artists working outside the mainstream.', NULL),
    -- Alternative Radio | https://www.alternativeradio.org/
    (1528, 'ciut', 'ciut-alternative-radio', 'A syndicated public affairs talk programme presenting analysis and viewpoints often overlooked in mainstream media.', 'https://www.alternativeradio.org/'),
    -- Moovin\' In the Right Direction | existing export description
    (1551, 'ciut', 'ciut-moovin-in-the-right-direction', 'Independent electronic music from established and emerging Canadian and international artists, with guest DJ sets, interviews and event coverage.', NULL),
    -- The Green Majority | existing export description
    (1556, 'ciut', 'ciut-the-green-majority', 'Environmental news and analysis connecting ecological issues with social justice, grassroots activism and democratic change.', NULL),
    -- What Do You Do? | existing export description
    (1586, 'cfru', 'cfru-what-do-you-do', 'Interviews with people from a variety of career and educational backgrounds, exploring their personal experiences and unique perspectives.', NULL),
    -- New or Never | existing export description
    (1591, 'cfru', 'cfru-new-or-never', 'An eclectic selection of newly released music from CFRU''s library, accompanied by discussions of new books, ideas and cultural developments.', NULL),
    -- Uncool | existing export description
    (1608, 'cfru', 'cfru-uncool', 'A mix of varied music and interviews, presented with a playful, eclectic sensibility.', NULL),
    -- Hellfire Radio | https://www.cfru.ca/wp-content/uploads/2023/12/Programming-Department-Year-End-Review-2023.pdf
    (1620, 'cfru', 'cfru-hellfire-radio', 'Classic metal and music from other genres, with interviews and occasional live performances.', NULL),
    -- Jitterbuggin | existing export description
    (1627, 'cfru', 'cfru-jitterbuggin', 'Upbeat, dance-oriented vintage sounds including swing, jive, rock and roll, R&B and rockabilly, with Canadian performers in the mix.', NULL),
    -- Indigenous Musicians playlist! | existing export description
    (1628, 'cfru', 'cfru-indigenous-musicians-playlist', 'A curated selection of music by Indigenous artists, commemorating the National Day for Truth and Reconciliation.', NULL),
    -- Under the Needle | https://kexp.org/undertheneedle/
    (1783, 'cfru', 'cfru-under-the-needle', 'Selected live in-studio performances from KEXP, offering an eclectic range of established and emerging artists across musical genres.', NULL),
    -- Samaismela Music Show + CFRU Playlist | existing export description
    (2205, 'cfru', 'cfru-samaismela-music-show-cfru-playlist', 'A Samaismela Music Show playlist followed by additional tracks from CFRU''s music collection.', NULL),
    -- Solipsistic Retreat | existing export description
    (2653, 'cfru', 'cfru-solipsistic-retreat', 'An algorithmically curated morning music show exploring sounds beyond conventional genre boundaries.', NULL),
    -- CFRU Prisoners’ Justice Day programming | existing export description
    (2678, 'cfru', 'cfru-cfru-prisoners-justice-day-programming', 'Special programming commemorating Prisoners'' Justice Day, focused on prison justice, solidarity and remembering people who have died in custody.', NULL),
    -- CFRU Live from Riverfest Elora! | https://riverfestelora.com/
    (2778, 'cfru', 'cfru-cfru-live-from-riverfest-elora', 'Live festival broadcasts from Riverfest Elora, featuring music selected by CFRU presenters on site.', 'https://riverfestelora.com/'),
    -- A Multilingual Affair | existing export description
    (3033, 'cfru', 'cfru-a-multilingual-affair', 'Uplifting music and inspirational spoken-word segments in English, French and Spanish.', NULL),
    -- CFRU Move-In Day Broadcasts! | existing export description
    (3291, 'cfru', 'cfru-cfru-move-in-day-broadcasts', 'Live campus radio coverage from the University of Guelph as students arrive for Move-In Days, with rotating CFRU presenters.', NULL),
    -- Bike the Night! | existing export description
    (3445, 'cfru', 'cfru-bike-the-night', 'A live broadcast from downtown Guelph''s Bike the Night event.', NULL),
    -- Volunteer Playlist | existing export description
    (3686, 'cfru', 'cfru-volunteer-playlist', 'New music from CFRU''s collection, selected by a station volunteer.', NULL),
    -- CFRU Live at Clubs Days! | existing export description
    (3689, 'cfru', 'cfru-cfru-live-at-clubs-days', 'Live campus radio coverage of University of Guelph Clubs Days.', NULL),
    -- Night Beach | existing export description
    (8658, 'cfru', 'cfru-night-beach', 'An eclectic selection of music curated by musicians Lisa Conway and Andrew Collins.', NULL),
    -- Art Not Shame Panel Discussion | existing export description
    (9234, 'cfru', 'cfru-art-not-shame-panel-discussion', 'A recorded panel discussion from the Art Not Shame Mural Display event in Guelph.', NULL),
    -- CFRU Selector | existing export description
    (13298, 'cfru', 'cfru-cfru-selector', 'A selection of recent tracks added to CFRU''s music library, presented by rotating station hosts.', NULL),
    -- National Day for Truth and Reconciliation | existing export description
    (14544, 'cfru', 'cfru-national-day-for-truth-and-reconciliation', 'Special programming recognizing Canada''s National Day for Truth and Reconciliation.', NULL),
    -- CSA Election Forum! | existing export description
    (16921, 'cfru', 'cfru-csa-election-forum', 'Live coverage of the University of Guelph Central Student Association election forum.', NULL),
    -- IF 2023 | existing export description
    (30061, 'cfru', 'cfru-if-2023', 'Featured audio and performances from the 2023 Improvisation Festival.', NULL),
    -- CFRU Live from 10C! | existing export description
    (35978, 'cfru', 'cfru-cfru-live-from-10c', 'Live interviews recorded during 10C''s fifteenth-anniversary celebration in downtown Guelph.', NULL),
    -- Feeding Tummies and Souls | https://www.cfru.ca/wp-content/uploads/2023/12/Programming-Department-Year-End-Review-2023.pdf
    (37839, 'cfru', 'cfru-feeding-tummies-and-souls', 'A special broadcast from the Feeding Tummies and Souls community event.', NULL),
    -- CFR Booo! | existing export description
    (38498, 'cfru', 'cfru-cfr-booo', 'A special Halloween-themed broadcast from CFRU.', NULL),
    -- Apollo Suns live on CFRU! | https://apollosunsmusic.bandcamp.com/
    (57654, 'cfru', 'cfru-apollo-suns-live-on-cfru', 'A live performance by Winnipeg''s Apollo Suns, blending instrumental jazz, rock and psychedelic music with dancefloor-oriented grooves.', NULL),
    -- Slaughter Beach Who | existing export description
    (64080, 'cfru', 'cfru-slaughter-beach-who', 'A music special spotlighting the band Slaughter Beach, Dog.', NULL),
    -- Long Live the Hip! | existing export description
    (64927, 'cfru', 'cfru-long-live-the-hip', 'A musical tribute to the Tragically Hip''s album Phantom Power, marking its anniversary re-release.', NULL),
    -- National Day of Remembrance and Action on Violence Against Women | existing export description
    (69374, 'cfru', 'cfru-national-day-of-remembrance-and-action-on-violence-against-women', 'Special programming commemorating the National Day of Remembrance and Action on Violence Against Women.', NULL),
    -- Storied Lives | existing export description
    (73526, 'cfru', 'cfru-storied-lives', 'People with lived experience of poverty share their stories, challenging assumptions about its causes through a community-based Guelph research project.', NULL),
    -- Better Me, Better World | https://www.journeytobeyou.com/about-annie/
    (93841, 'cfru', 'cfru-better-me-better-world', 'Certified life coach Annie Gyg explores personal growth, self-awareness, authentic living and empowerment for people seeking positive change.', 'https://www.journeytobeyou.com/'),
    -- The Explorer | existing export episode AI descriptions (multiple broadcasts)
    (97169, 'cfru', 'cfru-the-explorer', 'An exploration of new underground and indie rock releases, also branching into funk, jazz and psychedelic rock.', NULL),
    -- Speaking Science | existing export description
    (102180, 'cfru', 'cfru-speaking-science', 'A science show taking a deep dive into a different topic each episode, with stories, interesting facts and discussions of scientific papers.', NULL),
    -- A Little Leverage – Live on CFRU! | existing export description
    (106333, 'cfru', 'cfru-a-little-leverage-live-on-cfru', 'A live in-studio performance and interview with A Little Leverage.', NULL),
    -- Student Revolutions | existing export description
    (113749, 'ciut', 'ciut-student-revolutions', 'A talk programme exploring the history of student solidarity and activism and the changes student movements have brought about.', NULL),
    -- Lovers Rotation | existing export description
    (113758, 'ciut', 'ciut-lovers-rotation', 'A tender mix of Afrobeats and R&B exploring softer music across the Black diaspora.', NULL),
    -- DJ Mixes | existing export description
    (113793, 'ciut', 'ciut-dj-mixes', 'A rotating selection of guest DJ mixes, with each DJ bringing their own musical style.', NULL),
    -- The Waveform | existing export description
    (113803, 'ciut', 'ciut-the-waveform', 'A journey through Canadian independent pop and rock, exploring subgenres such as psychedelic rock, bedroom pop and electronic funk.', NULL),
    -- CanQueer | https://podcasts.apple.com/ca/podcast/canqueer/id1559549190
    (114376, 'ciut', 'ciut-canqueer', 'An archive of Canadian LGBTQ+ current affairs, discussing news and contemporary issues facing queer communities.', 'https://podcasts.apple.com/ca/podcast/canqueer/id1559549190'),
    -- Making Contact | existing export description
    (125772, 'cfru', 'cfru-making-contact', 'Independent public affairs reporting in a magazine and documentary format, presented as compact weekly episodes.', NULL),
    -- The Alt Fix | existing export description
    (132413, 'cfru', 'cfru-the-alt-fix', 'New and classic alternative pop, rock and folk, balancing mellow listening with energetic tracks and musical discovery.', NULL),
    -- From Diaspora With Love | existing export description
    (146152, 'cfru', 'cfru-from-diaspora-with-love', 'Hip-hop, rock and electronic music celebrating the diverse sounds and perspectives of Iranian artists across the global diaspora.', NULL),
    -- World Poetry Day 2024! | existing export description
    (155860, 'cfru', 'cfru-world-poetry-day-2024', 'Recordings from the Guelph Poets Society marking World Poetry Day.', NULL),
    -- CIUT Listeners\' Den | existing export description
    (161178, 'ciut', 'ciut-ciut-listeners-den', 'A rotating listener-hosted programme where community members present their own music selections.', NULL),
    -- Student documentary | existing export description
    (163072, 'cfru', 'cfru-student-documentary', 'A student documentary examining high-school students'' responses to the 1 Million March and the accompanying counter-protests.', NULL),
    -- Calderalls live on CFRU! | existing export description
    (172444, 'cfru', 'cfru-calderalls-live-on-cfru', 'A live studio performance by the Calderalls, presented as part of CFRU''s Green Screen sessions.', NULL),
    -- Interview with SHEBAD! | existing export description
    (180824, 'cfru', 'cfru-interview-with-shebad', 'An interview with members of SHEBAD, a Guelph music and art project.', NULL),
    -- Live in-studio performance! | existing export description
    (180827, 'cfru', 'cfru-live-in-studio-performance', 'A live in-studio performance by members of the band Strawberry Jam, hosted by Karim Mosna.', NULL),
    -- Live performance by Matt and Sophia! | existing export description
    (181997, 'cfru', 'cfru-live-performance-by-matt-and-sophia', 'Matt and Sophia from Strawberry Jam perform live in CFRU''s studio with host Karim Mosna.', NULL),
    -- messlure live on CFRU! | existing export description
    (190900, 'cfru', 'cfru-messlure-live-on-cfru', 'A live studio performance by messlure on CFRU.', NULL),
    -- Green Screen Dream Machine archives | existing export description
    (254890, 'cfru', 'cfru-green-screen-dream-machine-archives', 'Encore broadcasts of live concerts recorded in CFRU''s Green Screen Dream Machine series.', NULL),
    -- Sorry, Peach – Live on CFRU! | existing export description
    (260381, 'cfru', 'cfru-sorry-peach-live-on-cfru', 'A live in-studio performance by Sorry, Peach, hosted by CFRU''s Green Screen Team.', NULL),
    -- Mary Shelley live on CFRU! | existing export description
    (260419, 'cfru', 'cfru-mary-shelley-live-on-cfru', 'A live performance by the band Mary Shelley, presented by CFRU''s Green Screen Team.', NULL),
    -- Green Screen CFRU LIVE archives | existing export description
    (264070, 'cfru', 'cfru-green-screen-cfru-live-archives', 'Archived CFRU Green Screen sessions featuring live performances by visiting musical acts.', NULL),
    -- Radio TET: La Voz de los Trabajadores Extranjeros Temporales en Canadá | existing export description
    (269929, 'ckut', 'ckut-radio-tet-la-voz-de-los-trabajadores-extranjeros-temporales-en-canada', 'A magazine for Latino temporary foreign workers in Canada, covering the experiences and concerns of people working in agriculture, food production, employment agencies and other sectors.', NULL),
    -- Alternative Radio | existing export description
    (269931, 'ckut', 'ckut-alternative-radio', 'Independent public-affairs commentary and analysis emphasizing perspectives that receive little attention in corporate media.', NULL),
    -- Other Worlds on Earth | existing export description
    (269934, 'ckut', 'ckut-other-worlds-on-earth', 'An exploratory discussion of counterculture, alternative histories, altered states, ethnobotany, anthropology and esoteric ideas, with a romantic and utopian outlook.', NULL),
    -- Future Is Now | existing export description
    (269935, 'ckut', 'ckut-future-is-now', 'Stories of artists and arts projects working toward social change, with an emphasis on hopeful and inspiring examples.', NULL),
    -- electronic intifada | existing export description
    (269936, 'ckut', 'ckut-electronic-intifada', 'Independent news and educational coverage of Palestine, Palestinian culture, people, politics and international affairs.', NULL),
    -- Gay & Grey Live | existing export description
    (269937, 'ckut', 'ckut-gay-grey-live', 'A community-oriented program centered on English-speaking LGBTQIA+ seniors in Montreal, mutual aid, inclusion and reducing isolation.', NULL),
    -- Points de vue / Viewpoints | existing export description
    (269938, 'ckut', 'ckut-points-de-vue-viewpoints', 'A weekly bilingual news magazine showcasing local journalism and community stories reported across Canada.', NULL),
    -- WINGS | existing export description
    (269939, 'ckut', 'ckut-wings', 'Women-centered international news and current affairs from the Women''s International News Gathering Service.', NULL),
    -- What’s Up With Work Lately? | existing export description
    (269946, 'ckut', 'ckut-whats-up-with-work-lately', 'Conversations about youth employment, affordability and the Canadian economy, with a particular emphasis on young people facing barriers in Montreal.', NULL),
    -- The Environment in Canada | existing export description
    (269947, 'ckut', 'ckut-the-environment-in-canada', 'Environmental issues in Canada, including climate change, biodiversity, pollution, renewable energy and the rights of nature, from an advocacy perspective.', NULL),
    -- Alright, Now What? | existing export description
    (269949, 'ckut', 'ckut-alright-now-what', 'Conversations with Canadian Women''s Foundation experts and partners examining current issues through an intersectional feminist lens.', NULL),
    -- Girls Meet World | existing export description
    (269972, 'ckut', 'ckut-girls-meet-world', 'Discussion of politics, women''s experiences and contemporary Gen Z culture, including online identity, cancel culture and digital access to knowledge.', NULL),
    -- Local Journalism Initiative Stories | existing export description
    (269973, 'ckut', 'ckut-local-journalism-initiative-stories', 'Local news reporting from CKUT''s Local Journalism Initiative.', NULL),
    -- Radio AlHara | existing export description
    (269978, 'ckut', 'ckut-radio-alhara', 'Monthly conversations with musicians and artists hosted by Stefan Christoff for Palestine-based Radio AlHara.', NULL),
    -- Radio Renoviction | existing export description
    (269979, 'ckut', 'ckut-radio-renoviction', 'Personal stories, information and analysis about Montreal housing displacement, gentrification and renovictions, with attention to possible solutions.', NULL),
    -- Ask Miss Chris | existing export description
    (269980, 'ckut', 'ckut-ask-miss-chris', 'An interactive queer community show with interviews with local queer and trans musicians, DJs and performers, alongside listener calls.', NULL),
    -- STEMinism | existing export description
    (269984, 'ckut', 'ckut-steminism', 'Accessible interviews and discussions about current scientific research by underrepresented groups in STEM, accompanied by local music.', NULL),
    -- Noise Not Borders presents: La Hora del Ruido | existing export description
    (269986, 'ckut', 'ckut-noise-not-borders-presents-la-hora-del-ruido', 'Music from bands in the global underground selected by the organizers of Montreal''s Noise Not Borders arts festival.', NULL),
    -- Show For Children | existing export description
    (269987, 'ckut', 'ckut-show-for-children', 'Enigmatic, eclectic sound journeys drawn from both anonymous and identifiable sources, in the tradition of experimental late-night radio.', NULL),
    -- ATTIK | existing export description
    (269989, 'ckut', 'ckut-attik', 'Intimate, atmosphere-driven audio capsules evoking particular places, imagined spaces or moments in time.', NULL),
    -- Voices of Montreal: Panacea | existing export description
    (269990, 'ckut', 'ckut-voices-of-montreal-panacea', 'Open conversations about mental health, foundational mental-health knowledge and lived experiences of mental illness, interspersed with music.', NULL),
    -- Harbinger Showcase | existing export description
    (269995, 'ckut', 'ckut-harbinger-showcase', 'A selection of highlights from Canadian progressive podcasts about politics, technology, society and current affairs.', NULL),
    -- All Kanien’kéha Radio | existing export description
    (269999, 'ckut', 'ckut-all-kanienkeha-radio', 'A rebroadcast of community radio from Kanehsatà:ke delivered entirely in the Mohawk language, Kanien’kéha.', NULL),
    -- Voices of Montreal: New Voices | existing export description
    (270038, 'ckut', 'ckut-voices-of-montreal-new-voices', 'An opportunity to hear new community-radio voices as participants learn and practice live broadcasting with CKUT''s spoken-word team.', NULL),
    -- International Radio Report | existing export description
    (270039, 'ckut', 'ckut-international-radio-report', 'Analysis of journalism and the media, including censorship, copyright, media ownership and domestic and international developments.', NULL),
    -- Free Kick | existing export description
    (270040, 'ckut', 'ckut-free-kick', 'A playful freeform world music program mixing familiar favorites, obscure discoveries and unconventional sounds.', NULL),
    -- Modular Systems | existing export description
    (270041, 'ckut', 'ckut-modular-systems', 'An exploration of electronic music from past to future, spanning experimental sounds, dub, house, drone and techno.', NULL),
    -- Future Classic Radio | existing export description
    (270042, 'ckut', 'ckut-future-classic-radio', 'A groove-driven electronic and dance music mix drawing on electro, funk, techno, house, rare groove, beats and dancefloor jazz.', NULL),
    -- Mind, Soul, & Spirit | existing export description
    (270043, 'ckut', 'ckut-mind-soul-spirit', 'Gospel music featuring local recordings, Montreal concerts and community events.', NULL),
    -- Tiempo Latino | existing export description
    (270044, 'ckut', 'ckut-tiempo-latino', 'A long-running bilingual show celebrating Latin American culture in Spanish and English.', NULL),
    -- The Magic Roundabout | existing export description
    (270045, 'ckut', 'ckut-the-magic-roundabout', 'A collective of DJs selecting varied, joyful and approachable musical styles.', NULL),
    -- Masters at Work | existing export description
    (270046, 'ckut', 'ckut-masters-at-work', 'Hip-hop spanning old-school classics, new-school releases and other urban music.', NULL),
    -- Howls From Hell | existing export description
    (270047, 'ckut', 'ckut-howls-from-hell', 'A heavy music show dedicated to metal''s most brutal and uncompromising sounds.', NULL),
    -- Disaster Sources | existing export description
    (270048, 'ckut', 'ckut-disaster-sources', 'Extreme, experimental and unusual music selections, past and present, with a deliberately unconventional outlook.', NULL),
    -- Skewing The Waves | existing export description
    (270049, 'ckut', 'ckut-skewing-the-waves', 'New developments and discoveries in no wave, new wave and post-punk.', NULL),
    -- West Indian Rhythms | existing export description
    (270050, 'ckut', 'ckut-west-indian-rhythms', 'Caribbean cultural programming and music, including compas, reggae, calypso, soca and dancehall.', NULL),
    -- Stereophobic | https://ckut.ca/table
    (270051, 'ckut', 'ckut-stereophobic', 'An adventurous, immersive sound journey with a psychedelic and mind-bending sensibility.', NULL),
    -- Utopia’s Paradise | existing export description
    (270052, 'ckut', 'ckut-utopias-paradise', 'Underground disco, garage classics and deep house for late-night dancing.', NULL),
    -- WEFUNK | https://www.wefunkradio.com/about/
    (270053, 'ckut', 'ckut-wefunk', 'Groove-oriented mixes of hip-hop, funk and soul, digging into the genres'' history, rare recordings, jazz roots, classics and contemporary releases.', NULL),
    -- Soca Sessions | existing export description
    (270054, 'ckut', 'ckut-soca-sessions', 'Soca music celebrating Caribbean culture in Montreal.', NULL),
    -- The Mash Time Show | existing export description
    (270055, 'ckut', 'ckut-the-mash-time-show', 'Late-night hip-hop, reggae, R&B and calypso selections from veteran DJ Smokey.', NULL),
    -- Québec-Acadie en Musique | existing export description
    (270056, 'ckut', 'ckut-quebec-acadie-en-musique', 'Music from Quebec and Acadia, spanning traditional folk, country, Cajun, popular songs and occasional retro selections.', NULL),
    -- The Weekend Groove | https://ckut.ca/playlists/shows/31388
    (270057, 'ckut', 'ckut-the-weekend-groove', 'R&B, soul, neo-soul and funk alongside hip-hop, reggae, gospel, smooth jazz and spoken word, highlighting independent and local artists as well as classics.', NULL),
    -- Samedi Midi Inter | existing export description
    (270058, 'ckut', 'ckut-samedi-midi-inter', 'French-language information and news directed toward Montreal''s Haitian community.', NULL),
    -- Funky Revolutions | existing export description
    (270059, 'ckut', 'ckut-funky-revolutions', 'Groove-driven music tracing the history of African diaspora sounds and their influence around the world.', NULL),
    -- Listening To Latin America: Macondo | existing export description
    (270060, 'ckut', 'ckut-listening-to-latin-america-macondo', 'Latin American music and cultural news for Montreal''s Latin American community.', NULL),
    -- Macondo | existing export description
    (270061, 'ckut', 'ckut-macondo', 'Latin American music and cultural news for Montreal''s Latin American community.', NULL),
    -- Café | existing export description
    (270062, 'ckut', 'ckut-cafe', 'French-language coverage of arts and culture.', NULL),
    -- Listening To Latin America | existing export description
    (270063, 'ckut', 'ckut-listening-to-latin-america', 'An exploration of Latin American culture and the arts.', NULL),
    -- Montreal Sound Ark | existing export description
    (270064, 'ckut', 'ckut-montreal-sound-ark', 'Archival selections from Montreal''s underground music scene, drawn from the collections of Archive Montreal.', NULL),
    -- Jazz Amuck | existing export description
    (270065, 'ckut', 'ckut-jazz-amuck', 'Free jazz and exploratory, avant-garde improvised music.', NULL),
    -- LegalEase | existing export description
    (270066, 'ckut', 'ckut-legalease', 'Community-focused discussion of legal issues, hosted by Montreal law students.', NULL),
    -- Butcher T’s Noon Time Cuts | existing export description
    (270067, 'ckut', 'ckut-butcher-ts-noon-time-cuts', 'Interviews with local and international artists alongside old- and new-school soul, R&B, hip-hop, funk and reggae.', NULL),
    -- Prison Radio | existing export description
    (270068, 'ckut', 'ckut-prison-radio', 'A critical examination of incarceration, policing and criminalization, bringing incarcerated people''s voices and prisoner struggles into public discussion.', NULL),
    -- Francis et les Exerciseurs | existing export description
    (270069, 'ckut', 'ckut-francis-et-les-exerciseurs', 'An adventurous mix of avant-garde, electroacoustic, noise, obscure pop and musique concrète, challenging traditional musical conventions.', NULL),
    -- Off The Hour: Friday News Collective | existing export description
    (270070, 'ckut', 'ckut-off-the-hour-friday-news-collective', 'Locally focused news and discussion from CKUT''s news collective.', NULL),
    -- Montreal Mosaic | existing export description
    (270071, 'ckut', 'ckut-montreal-mosaic', 'Stories about newcomers to Montreal, Quebec and Canada, exploring settlement, belonging and identity.', NULL),
    -- Chaud Pour le Mont-Stone | existing export description
    (270072, 'ckut', 'ckut-chaud-pour-le-mont-stone', 'Live experimental sound manipulation combining a dozen or more audio sources.', NULL),
    -- The Morning Detour | existing export description
    (270073, 'ckut', 'ckut-the-morning-detour', 'Black culture, celebrity interviews and contemporary hip-hop and R&B, presented with an energetic community focus.', NULL),
    -- You Need A Heart To Live 2 | https://ckut.ca/playlists/Y22022
    (270074, 'ckut', 'ckut-you-need-a-heart-to-live-2', 'A late-night mix of electronic, techno, house and experimental sounds alternating between smoky downtempo moods and faster tempos.', NULL),
    -- L’aire du Diable | existing export description
    (270075, 'ckut', 'ckut-laire-du-diable', 'A live radio laboratory for sound creation, interviews and documentaries exploring art and life.', NULL),
    -- Survivor’s Corner | existing export description
    (270076, 'ckut', 'ckut-survivors-corner', 'Reggae selections for a relaxed end to the evening or start to the morning.', NULL),
    -- Listen! You Smell Something? | existing export description
    (270077, 'ckut', 'ckut-listen-you-smell-something', 'A distinctly vintage-feeling funk show with excursions into blues and soul.', NULL),
    -- Off The Hour: No Borders Media | existing export description
    (270078, 'ckut', 'ckut-off-the-hour-no-borders-media', 'Reports and voices from migrant justice and Indigenous solidarity activism.', NULL),
    -- Off The Hour: Labour Radio | existing export description
    (270079, 'ckut', 'ckut-off-the-hour-labour-radio', 'News and issues affecting workers, labour movements and unemployed people.', NULL),
    -- Off The Hour: La Voix des Immigrants | existing export description
    (270080, 'ckut', 'ckut-off-the-hour-la-voix-des-immigrants', 'French-language coverage of issues affecting immigrants in Montreal and beyond.', NULL),
    -- Upstage | existing export description
    (270081, 'ckut', 'ckut-upstage', 'Interviews, reports and features highlighting Montreal''s performing artists, directors and event organizers overlooked by mainstream arts outlets.', NULL),
    -- Dromotexte | existing export description
    (270082, 'ckut', 'ckut-dromotexte', 'Spoken-word, literary and artistic recordings presented in sequence with commentary.', NULL),
    -- Pirate Bloc Radio | existing export description
    (270083, 'ckut', 'ckut-pirate-bloc-radio', 'Emerging digital and media art practices and discussions of how technology influences society.', NULL),
    -- Positive Vibes | existing export description
    (270084, 'ckut', 'ckut-positive-vibes', 'Reggae in many forms, including roots, rub-a-dub, ska, dancehall and vintage rarities.', NULL),
    -- Voices of Montreal: Radio Moon | existing export description
    (270085, 'ckut', 'ckut-voices-of-montreal-radio-moon', 'Creative community radio produced by people living with mental health challenges, in collaboration with Montreal''s Forward House.', NULL),
    -- Voices of Montreal: Tranzister Radio | existing export description
    (270086, 'ckut', 'ckut-voices-of-montreal-tranzister-radio', 'A talk show by and for trans people, providing a platform for trans voices.', NULL),
    -- Venus Radio | existing export description
    (270087, 'ckut', 'ckut-venus-radio', 'A collective music show amplifying feminist, queer, female, trans and gender-nonconforming perspectives.', NULL),
    -- The Empower Hour | existing export description
    (270089, 'ckut', 'ckut-the-empower-hour', 'Inspirational programming celebrating Black excellence and aiming to uplift listeners.', NULL),
    -- Time Is 4 Clocks | https://ckut.ca/playlists/shows/18019
    (270090, 'ckut', 'ckut-time-is-4-clocks', 'An atmospheric, exploratory music and sound program concerned with the ways sound and storytelling evoke space and time.', NULL),
    -- Enough Is More Than A Feast | existing export description
    (270091, 'ckut', 'ckut-enough-is-more-than-a-feast', 'Late-night DJ selections by anabasine and Jargoness of Montreal''s Lagom crew.', NULL),
    -- Under The Olive Tree | existing export description
    (270092, 'ckut', 'ckut-under-the-olive-tree', 'News, discussion and analysis centered on Palestine and Palestine solidarity activism in Quebec and elsewhere.', NULL),
    -- William Shatner’s Whiskey Tears | existing export description
    (270093, 'ckut', 'ckut-william-shatners-whiskey-tears', 'Freeform late-night programming produced by McGill students.', NULL),
    -- Folk Directions | existing export description
    (270094, 'ckut', 'ckut-folk-directions', 'Traditional and contemporary folk music alongside music informed by folk traditions.', NULL),
    -- Off The Hook | https://ckut.ca/playlists/OH2025
    (270095, 'ckut', 'ckut-off-the-hook', 'A long-running underground hip-hop program with DJ selections and live freestyle phone-ins.', NULL),
    -- Older Women Live | existing export description
    (270096, 'ckut', 'ckut-older-women-live', 'A show amplifying older women''s voices and helping make media and technology more accessible.', NULL),
    -- In The Motherhood | existing export description
    (270097, 'ckut', 'ckut-in-the-motherhood', 'Discussion of motherhood and parenting from a feminist viewpoint, with a Montreal focus.', NULL),
    -- ToutEs ou pantoute | existing export description
    (270098, 'ckut', 'ckut-toutes-ou-pantoute', 'An interview and discussion podcast examining personal, political and social subjects from feminist, queer and interregional perspectives.', NULL),
    -- Amandla | existing export description
    (270099, 'ckut', 'ckut-amandla', 'African current affairs analysis and reporting spanning the continent and looking beyond mainstream headlines.', NULL),
    -- Jazz Euphorium | existing export description
    (270100, 'ckut', 'ckut-jazz-euphorium', 'Jazz across styles, with interviews, studio performances and coverage of local jazz events.', NULL),
    -- Lo Signal | existing export description
    (270101, 'ckut', 'ckut-lo-signal', 'Multiple perspectives on Montreal''s underground electronic music scene and other electronic music communities.', NULL),
    -- ffiles | existing export description
    (270102, 'ckut', 'ckut-ffiles', 'Intersectional feminist community-media programming.', NULL),
    -- If You Got Ears | existing export description
    (270103, 'ckut', 'ckut-if-you-got-ears', 'An exploratory sound program devoted to noise, electroacoustic music, musique actuelle and related forms of experimental sound.', NULL),
    -- Radyo Kapwa | existing export description
    (270104, 'ckut', 'ckut-radyo-kapwa', 'Celebrating the diversity of Filipino communities and cultures and people with connections to the Philippines.', NULL),
    -- All Da Way Live | existing export description
    (270105, 'ckut', 'ckut-all-da-way-live', 'Classic and contemporary hip-hop, listener requests, local artists and weekly cyphers, rooted in Montreal''s hip-hop community.', NULL),
    -- Off The Hour: The Avalanche | existing export description
    (270106, 'ckut', 'ckut-off-the-hour-the-avalanche', 'A news and public-affairs show centering disability justice and welcoming people of all abilities.', NULL),
    -- Audio Smut | existing export description
    (270107, 'ckut', 'ckut-audio-smut', 'An affirming, queer-positive discussion of sexuality, personal experiences, fears and fantasies.', NULL),
    -- Free City Radio | existing export description
    (270108, 'ckut', 'ckut-free-city-radio', 'Progressive perspectives on grassroots activism, culture and the arts.', NULL),
    -- Terminal 5 | https://ckut.ca/playlists/T5
    (270109, 'ckut', 'ckut-terminal-5', 'An exploration of unusual soundtracks, ambient music, avant-garde sounds, folk visionaries and modern variants of folk music.', NULL),
    -- The Sleepy King | https://ckut.ca/playlists/shows/2639
    (270110, 'ckut', 'ckut-the-sleepy-king', 'A dreamlike mixture of poetry and eclectic music selected by Benoît Chaput and guests.', NULL),
    -- Out Of The Void | https://ckut.ca/playlists/OV
    (270111, 'ckut', 'ckut-out-of-the-void', 'An uplifting late-night freeform music and conversation program that ranges freely across genres.', NULL),
    -- Zoë’s Hour | https://ckut.ca/playlists/ZC
    (270112, 'ckut', 'ckut-zoes-hour', 'Playful, freeform experimental music with occasional guest sets and live performances.', NULL),
    -- WarpCor | existing export description
    (270113, 'ckut', 'ckut-warpcor', 'Expressive collages of soulful sounds and music, presented with an informal, improvisational feel.', NULL),
    -- Full Circle | existing export description
    (270114, 'ckut', 'ckut-full-circle', 'Reggae and its influence on music worldwide, with artist interviews, live sessions, background and occasional poetry.', NULL),
    -- Hotel Du Blues | existing export description
    (270115, 'ckut', 'ckut-hotel-du-blues', 'A broad selection of blues music and closely related sounds for late-night listening.', NULL),
    -- The New Spins Library | existing export description
    (270116, 'ckut', 'ckut-the-new-spins-library', 'New releases and interviews, together with news, arts and culture features.', NULL),
    -- Space Plane | existing export description
    (270117, 'ckut', 'ckut-space-plane', 'Eclectic musical mixes interwoven with comedy sketches and radio drama about outer space, the occult and otherworldly beings.', NULL),
    -- Easy Sonic Living | existing export description
    (270118, 'ckut', 'ckut-easy-sonic-living', 'Live experimental sound remixes exploring strange subjects and unusual found audio from the internet.', NULL),
    -- VOKO – Voice of Korea | existing export description
    (270119, 'ckut', 'ckut-voko-voice-of-korea', 'Korean news, local events, culture, films and contemporary Korean music for Montreal''s Korean community.', NULL),
    -- The Montreal Sessions | existing export description
    (270120, 'ckut', 'ckut-the-montreal-sessions', 'Rotating musical programming curated by Montreal artists, DJs, labels, festivals and promoters during month-long residencies.', NULL),
    -- Soul Perspectives | existing export description
    (270121, 'ckut', 'ckut-soul-perspectives', 'Critical discussion of local, national and international issues of concern to Montreal''s Black community.', NULL),
    -- Marca-RO | existing export description
    (270122, 'ckut', 'ckut-marca-ro', 'A mix of news and music serving Montreal''s Romanian community.', NULL),
    -- Pir@te et Libres | existing export description
    (270123, 'ckut', 'ckut-pir-te-et-libres', 'Musicians, artists and activists discussing popular culture and anarchist issues.', NULL),
    -- The Suite Delite | existing export description
    (270124, 'ckut', 'ckut-the-suite-delite', 'A genre-crossing DJ mix of electro, house, disco, atmospheric beats and hip-hop.', NULL),
    -- Off The Hour: Unfit To Print | existing export description
    (270125, 'ckut', 'ckut-off-the-hour-unfit-to-print', 'A news program produced in collaboration with The McGill Daily''s volunteer journalists.', NULL),
    -- The Beat Power Hour | existing export description
    (270126, 'ckut', 'ckut-the-beat-power-hour', 'A late-night house music program featuring energetic dancefloor selections.', NULL),
    -- The Tuesday Morning After | existing export description
    (270127, 'ckut', 'ckut-the-tuesday-morning-after', 'A morning magazine mixing arts, culture, news and music.', NULL),
    -- Basabasa Soukousoukou Sounds | existing export description
    (270128, 'ckut', 'ckut-basabasa-soukousoukou-sounds', 'African musical traditions and their influence on global music, along with explorations of African life and culture.', NULL),
    -- Ecolibrium | existing export description
    (270129, 'ckut', 'ckut-ecolibrium', 'Local and international environmental issues, featuring perspectives from environmental activists and writers.', NULL),
    -- Kool Runnings | existing export description
    (270130, 'ckut', 'ckut-kool-runnings', 'Old-school Afrobeat through contemporary zouk, with comedy, audio documentaries, community updates and discussions of Black and international current affairs.', NULL),
    -- Harmony Express | https://ckut.ca/playlists/shows/308
    (270131, 'ckut', 'ckut-harmony-express', 'Sensual, groove-forward late-night dance music inspired by Montreal''s local club scene.', NULL),
    -- Drastic Plastic | existing export description
    (270132, 'ckut', 'ckut-drastic-plastic', 'Independent and unsigned rock-and-roll artists, presented with enthusiasm for the genre.', NULL),
    -- Underground Sounds | existing export description
    (270133, 'ckut', 'ckut-underground-sounds', 'Canadian independent music, particularly emerging artists and sounds from Montreal.', NULL),
    -- Off The Hour: En Profondeur | existing export description
    (270134, 'ckut', 'ckut-off-the-hour-en-profondeur', 'French-language news, current affairs and analysis.', NULL),
    -- Lesbo-sons | https://ckut.ca/playlists/LS
    (270135, 'ckut', 'ckut-lesbo-sons', 'French-language community radio centered on lesbian perspectives, queer issues and feminism.', NULL),
    -- The 27th Hour | existing export description
    (270136, 'ckut', 'ckut-the-27th-hour', 'Unruly rock-and-roll with excursions into free jazz, soul, raw 1960s rock, trashabilly and blues.', NULL),
    -- New Shit | existing export description
    (270137, 'ckut', 'ckut-new-shit', 'New music discoveries from Montreal and beyond, selected by a rotating collective.', NULL),
    -- Sound Of Soul | existing export description
    (270138, 'ckut', 'ckut-sound-of-soul', 'Funk, R&B and soul with particular attention to artists from the greater Montreal area.', NULL),
    -- Radio Is Dead | existing export description
    (270139, 'ckut', 'ckut-radio-is-dead', 'A laboratory for creative radio, including improvised sound collage, electroacoustic pieces, mixer experiments, synthesizers and unconventional audio effects.', NULL),
    -- Roots, Rock, Reggae | existing export description
    (270140, 'ckut', 'ckut-roots-rock-reggae', 'Roots reggae and related sounds selected by a team of hosts.', NULL),
    -- Adventures In Music | existing export description
    (270141, 'ckut', 'ckut-adventures-in-music', 'A musical journey across Celtic and Brazilian music, ambient soundscapes, ocean recordings and experimental audio.', NULL),
    -- Le Lendemain de la veille | existing export description
    (270142, 'ckut', 'ckut-le-lendemain-de-la-veille', 'The French-language edition of CKUT''s morning arts, culture, music and news magazine.', NULL),
    -- Latin Music Mondays | existing export description
    (270143, 'ckut', 'ckut-latin-music-mondays', 'Music from across Latin America, Canadian artists with Latin roots and sounds inspired by the region.', NULL),
    -- Made In Brazil | existing export description
    (270144, 'ckut', 'ckut-made-in-brazil', 'Music and ideas from Brazil.', NULL),
    -- World Skip The Beat | existing export description
    (270145, 'ckut', 'ckut-world-skip-the-beat', 'International artists and explorations of traditional music from different parts of the world.', NULL),
    -- Bhum Bhum Tyme | existing export description
    (270146, 'ckut', 'ckut-bhum-bhum-tyme', 'Classic R&B, soul, funk, Caribbean and other Black music styles, with discussion of the social contexts behind the recordings.', NULL),
    -- All Things McGill | existing export description
    (270147, 'ckut', 'ckut-all-things-mcgill', 'Student perspectives on McGill campus events, local news, culture and student life.', NULL),
    -- Desi Beats | existing export description
    (270148, 'ckut', 'ckut-desi-beats', 'Music celebrating Desi and South Asian sounds.', NULL),
    -- Bluegrass Rambling | existing export description
    (270149, 'ckut', 'ckut-bluegrass-rambling', 'Traditional bluegrass and folk music, especially the musical traditions of the Appalachian region.', NULL),
    -- Country Classics | existing export description
    (270150, 'ckut', 'ckut-country-classics', 'Classic country from the 1920s onward alongside contemporary roots and country music, highlighting Canada''s roots scene.', NULL),
    -- Cha Cha Cha In Blue | existing export description
    (270151, 'ckut', 'ckut-cha-cha-cha-in-blue', 'Blues across eras, artist interviews, event information, blues history, trivia and discussion of musicians'' equipment.', NULL),
    -- Ill Groove Garden | existing export description
    (270152, 'ckut', 'ckut-ill-groove-garden', 'Underground hip-hop music alongside discussion of contemporary issues affecting Black communities.', NULL),
    -- BLM 2020 Solidarity protest in Guelph (rebroadcast) | existing export description
    (277375, 'cfru', 'cfru-blm-2020-solidarity-protest-in-guelph-rebroadcast', 'A recorded broadcast from the 2020 Black Lives Matter solidarity protest in downtown Guelph, presented by Caribbean Anthology.', NULL),
    -- BLM 2020 Solidarity Protest from Fergus (rebroadcast) | existing export description
    (277377, 'cfru', 'cfru-blm-2020-solidarity-protest-from-fergus-rebroadcast', 'Audio recorded at the 2020 Black Lives Matter solidarity protest in Fergus, Ontario, including interviews with its organizers.', NULL),
    -- CFRU LIVE Green Screen archives | existing export description
    (277381, 'cfru', 'cfru-cfru-live-green-screen-archives', 'Encore presentations of CFRU''s Green Screen live in-studio performances.', NULL),
    -- National Indigenous Peoples Day | existing export description
    (281586, 'cfru', 'cfru-national-indigenous-peoples-day', 'Special programming honoring National Indigenous Peoples Day.', NULL),
    -- Chronic Hanna live on CFRU! | existing export description
    (281587, 'cfru', 'cfru-chronic-hanna-live-on-cfru', 'A live performance by Chronic Hanna, hosted by CFRU''s Green Screen Team.', NULL),
    -- daBOMBCast | existing export description
    (281592, 'cfru', 'cfru-dabombcast', 'Hip-hop music, commentary and discussions, with interviews spotlighting up-and-coming artists.', NULL),
    -- Nature and the Garden | existing export description
    (281597, 'cfru', 'cfru-nature-and-the-garden', 'A curious and free-ranging exploration of the natural world, emphasizing the surprising qualities of life on Earth.', NULL),
    -- in the moment | existing export description
    (281611, 'cfru', 'cfru-in-the-moment', 'Improvisation across free jazz, electroacoustic music, international sounds and jam bands, combined with interviews and scholarly discussion of how improvised music is created.', NULL),
    -- Full Force Machine live on CFRU! | existing export description
    (287267, 'cfru', 'cfru-full-force-machine-live-on-cfru', 'A live performance by Full Force Machine, presented by CFRU''s Green Screen Team.', NULL),
    -- Bent Neck & the Joints Live on CFRU! | existing export description
    (334993, 'cfru', 'cfru-bent-neck-the-joints-live-on-cfru', 'A live performance by Bent Neck & the Joints, hosted by the CFRU Live team.', NULL),
    -- Mi Chante | existing export description
    (356205, 'ckut', 'ckut-mi-chante', 'Arts and culture news linking Montreal''s Latin American and Spanish-speaking communities with their hometown cultural scenes.', NULL),
    -- Training Wheels | existing export description
    (358595, 'cfru', 'cfru-training-wheels', 'A collaborative broadcast featuring new station programmers alongside experienced CFRU staff.', NULL),
    -- CFRU Hillside Broadcast! | existing export description
    (364607, 'cfru', 'cfru-cfru-hillside-broadcast', 'Music and interviews recorded at the Hillside Festival in Guelph.', NULL),
    -- CFRU Hillside Archives! | existing export description
    (364609, 'cfru', 'cfru-cfru-hillside-archives', 'Archived Hillside Festival broadcasts featuring interviews with artists and contributions from CFRU''s community tent.', NULL),
    -- CFRU Live from Hillside! | existing export description
    (364848, 'cfru', 'cfru-cfru-live-from-hillside', 'Live radio programming from the 2023 Hillside Festival in Guelph.', NULL),
    -- Enobini live at CFRU! | existing export description
    (379771, 'cfru', 'cfru-enobini-live-at-cfru', 'A live in-studio performance by Enobini at CFRU.', NULL),
    -- Plato’s Rave | existing export description
    (383682, 'cfru', 'cfru-platos-rave', 'Danceable and adventurous electronic music spanning classic house, techno and experimental sounds, with an emphasis on new releases.', NULL),
    -- Disability Pride Month playlist | existing export description
    (392448, 'cfru', 'cfru-disability-pride-month-playlist', 'A music playlist selected in recognition of Disability Pride Month.', NULL),
    -- Sun Junkies live at CFRU! | existing export description
    (402015, 'cfru', 'cfru-sun-junkies-live-at-cfru', 'A live performance and interview with Sun Junkies at CFRU.', NULL),
    -- Monet & Christian live at CFRU! | existing export description
    (416622, 'cfru', 'cfru-monet-christian-live-at-cfru', 'Monet & Christian perform live and discuss their work in CFRU''s studio.', NULL),
    -- DAYTIME/NIGHTIME | existing export description
    (416626, 'cfru', 'cfru-daytime-nightime', 'A highly eclectic mix spanning bebop, psychedelic jazz, shoegaze, alternative rock and Renaissance music, with an evocative, nostalgic sensibility.', NULL),
    -- International Youth Day | existing export description
    (422731, 'cfru', 'cfru-international-youth-day', 'Grade eight students from Willow Road Public School present interviews about different career pathways for International Youth Day.', NULL),
    -- DAYTIME – NIGHTIME | existing export description
    (423025, 'cfru', 'cfru-daytime-nightime', 'A highly eclectic mix spanning bebop, psychedelic jazz, shoegaze, alternative rock and Renaissance music, with an evocative, nostalgic sensibility.', NULL),
    -- Gadfly live on CFRU! | existing export description
    (442182, 'cfru', 'cfru-gadfly-live-on-cfru', 'A live studio performance by Gadfly, presented by the CFRU Live team.', NULL),
    -- Lilt and Laughter | existing export description
    (464447, 'cfru', 'cfru-lilt-and-laughter', 'A special presentation of Lilt and Laughter hosted by Jay Wilson.', NULL),
    -- Passion Show | existing export description
    (474017, 'cfru', 'cfru-passion-show', 'A collaborative radio show focused on people''s passions, interests and the enthusiasm that drives them.', NULL),
    -- CFRU Move-In Day Broadcast! | existing export description
    (474019, 'cfru', 'cfru-cfru-move-in-day-broadcast', 'Live campus radio coverage from Branion Plaza during the University of Guelph''s Move-In Day.', NULL),
    -- Radio LVM: La Voz de los Migrantes | existing export description
    (504078, 'ckut', 'ckut-radio-lvm-la-voz-de-los-migrantes', 'A Spanish-language community magazine for migrants, including newcomers, asylum seekers and people with precarious immigration status.', NULL),
    -- CFRU Live from the Guelph Jazz Festival | existing export description
    (511787, 'cfru', 'cfru-cfru-live-from-the-guelph-jazz-festival', 'Live jazz performances broadcast from the Guelph Jazz Festival''s Market Square venue.', NULL),
    -- CFRU live from U of Guelph Clubs Days! | existing export description
    (522008, 'cfru', 'cfru-cfru-live-from-u-of-guelph-clubs-days', 'Live campus radio from the University of Guelph''s Clubs Days.', NULL),
    -- Apricity live at CFRU! | existing export description
    (541826, 'cfru', 'cfru-apricity-live-at-cfru', 'A live studio performance and interview with Apricity, hosted by the CFRU Live team.', NULL),
    -- The Visionists with Friendly Rich live at CFRU! | existing export description
    (549740, 'cfru', 'cfru-the-visionists-with-friendly-rich-live-at-cfru', 'An improvised live performance by Friendly Rich, Nicole S. Robertson and Christine Duncan as The Visionists, followed by an interview.', NULL),
    -- Around the Corner | existing export description
    (549927, 'ciut', 'ciut-around-the-corner', 'Toronto independent and alternative music, with local show recommendations, artist interviews, event organizers and live performances highlighting the city''s DIY scene.', NULL),
    -- The Visionists live at CFRU! | existing export description
    (549987, 'cfru', 'cfru-the-visionists-live-at-cfru', 'An improvised live performance by The Visionists, featuring Friendly Rich, Nichol S. Robertson and Christine Duncan, with an interview.', NULL),
    -- Ruby Doom live on CFRU! | existing export description
    (580471, 'cfru', 'cfru-ruby-doom-live-on-cfru', 'A live performance by Ruby Doom, presented by the CFRU Live team.', NULL),
    -- Whammer Jammer! | existing export description
    (599190, 'cfru', 'cfru-whammer-jammer', 'A rundown of the ten highest-charting albums of the week at CFRU.', NULL),
    -- A Weekend at Ramona’s, live on CFRU | existing export description
    (610469, 'cfru', 'cfru-a-weekend-at-ramonas-live-on-cfru', 'A live performance and interview with A Week at Ramona''s, hosted by Selena Andrez from The Alt Fix.', NULL),
    -- Interview with Tom Rush! | existing export description
    (617905, 'cfru', 'cfru-interview-with-tom-rush', 'An interview with singer-songwriter Tom Rush reflecting on his decades in the music industry and his early work with artists such as Joni Mitchell.', NULL),
    -- Sunday Driver | existing export description
    (621130, 'cfru', 'cfru-sunday-driver', 'An eclectic mix of new Canadian releases and vintage recordings, with occasional interviews and a community-minded approach.', NULL),
    -- Duke & Goldie live at CFRU! | existing export description
    (629862, 'cfru', 'cfru-duke-goldie-live-at-cfru', 'A live performance and interview with Duke & Goldie, hosted by the CFRU Live team.', NULL),
    -- Duke & Goldie and the Goddamsels live at CFRU! | existing export description
    (633043, 'cfru', 'cfru-duke-goldie-and-the-goddamsels-live-at-cfru', 'Live performances and interviews with Duke & Goldie and the Goddamsels, presented by the CFRU Live team.', NULL),
    -- Democracy Now Election Coverage | existing export description
    (640050, 'cfru', 'cfru-democracy-now-election-coverage', 'Independent news coverage and analysis of the 2024 United States elections from Democracy Now.', NULL),
    -- GUH live at CFRU! | existing export description
    (647662, 'cfru', 'cfru-guh-live-at-cfru', 'A live performance and interview with Guelph''s GUH, hosted by Jenny Mitchell.', NULL),
    -- Painting Pelicans live at CFRU! | existing export description
    (658523, 'cfru', 'cfru-painting-pelicans-live-at-cfru', 'A live performance and interview with Painting Pelicans, presented by the CFRU Live team.', NULL),
    -- Liam Ramshaw live at CFRU! | existing export description
    (675896, 'cfru', 'cfru-liam-ramshaw-live-at-cfru', 'A live performance and interview with Liam Ramshaw, hosted by the CFRU Live team.', NULL),
    -- The 1984 Gryphons Vanier Cup Story | existing export description
    (685636, 'cfru', 'cfru-the-1984-gryphons-vanier-cup-story', 'A sports documentary recounting the Guelph Gryphons'' unexpected victory in the 1984 Vanier Cup.', NULL),
    -- SHEBAD live at CFRU! | existing export description
    (694637, 'cfru', 'cfru-shebad-live-at-cfru', 'A live performance and conversation with Guelph music collective SHEBAD.', NULL),
    -- No Beauty live at CFRU! | existing export description
    (713422, 'cfru', 'cfru-no-beauty-live-at-cfru', 'A live performance and interview with No Beauty, hosted by the CFRU Live team.', NULL),
    -- Songs to My Ancestors | existing export description
    (718068, 'cfru', 'cfru-songs-to-my-ancestors', 'An experimental sound piece by Joni Cheung exploring Cantonese radio, diasporic connections, memory and the ways sound can bridge geographical distances.', NULL),
    -- The Gospel Potluck | existing export description
    (741405, 'cfru', 'cfru-the-gospel-potluck', 'Gospel, indie Christian music, hymns and spiritually themed songs, alongside progressive Christian perspectives on theology, religious life and faith deconstruction.', NULL),
    -- Flying Solo | existing export description
    (848378, 'cfru', 'cfru-flying-solo', 'First-time broadcasts by new CFRU radio volunteers, ranging from pilot episodes and trial shows to music playlists.', NULL),
    -- CFRU Unmonitored | existing export description
    (850563, 'cfru', 'cfru-cfru-unmonitored', 'A late-night music mix combining new releases, notable recordings and rarities.', NULL),
    -- C.F.R.U. Unmonitored | existing export description
    (850999, 'cfru', 'cfru-c-f-r-u-unmonitored', 'A midnight radio selection focused on introducing listeners to unfamiliar recordings and sounds.', NULL),
    -- SQUAT FM | existing export description
    (853447, 'ckut', 'ckut-squat-fm', 'Underground music discoveries from the Philippines and Southeast Asia.', NULL),
    -- CJ Cooper live at CFRU! | existing export description
    (864142, 'cfru', 'cfru-cj-cooper-live-at-cfru', 'A live performance by Guelph musician CJ Cooper, hosted by the CFRU Live team.', NULL),
    -- Career Pathways | existing export description
    (864323, 'cfru', 'cfru-career-pathways', 'Student-produced interviews with community members about their career journeys, exploring professions from engineering and teaching to law, creative work and business.', NULL),
    -- Nap Time | existing export description
    (880655, 'cfru', 'cfru-nap-time', 'A relaxed and humorous podcast in which comedian Renee Groux talks with other comedians about comedy, childhood and parenting.', NULL),
    -- Corduroy Bear live at CFRU! | existing export description
    (891084, 'cfru', 'cfru-corduroy-bear-live-at-cfru', 'A live performance by Guelph''s Corduroy Bear, presented by the CFRU Live team.', NULL),
    -- June Hawthorn live at CFRU! | existing export description
    (907161, 'cfru', 'cfru-june-hawthorn-live-at-cfru', 'A live studio performance by June Hawthorn, hosted by the CFRU Live team.', NULL),
    -- International Mother Language Day Radio | existing export description
    (909374, 'cfru', 'cfru-international-mother-language-day-radio', 'A multilingual celebration of linguistic and cultural diversity, blending brief greetings, stories, poems, reflections and music contributed by community members.', NULL),
    -- Elliott Brood interview – live! | existing export description
    (922447, 'cfru', 'cfru-elliott-brood-interview-live', 'A live interview with Canadian alternative country band Elliott Brood.', NULL),
    -- Superstar Crush live at CFRU! | https://www.youtube.com/watch?v=Oh5nNxZZDdg
    (922693, 'cfru', 'cfru-superstar-crush-live-at-cfru', 'A live performance by Hamilton power-pop band Superstar Crush, recorded at CFRU.', 'https://www.superstarcrush.com/'),
    -- CFRU Live Provincial Election Coverage! | existing export description
    (925575, 'cfru', 'cfru-cfru-live-provincial-election-coverage', 'Live election-night coverage of Ontario''s 44th provincial election, featuring discussion and interviews from the Open Sources Guelph team.', NULL),
    -- Bedtime Stories | existing export description
    (941603, 'cfru', 'cfru-bedtime-stories', 'Gentle, imaginative storytelling accompanied by harp music, presented by MacLeod the Bard.', NULL),
    -- Girls Rock Camp | existing export description
    (958845, 'cfru', 'cfru-girls-rock-camp', 'Recorded interviews and musical performances from the Girls Rock Camp events.', NULL),
    -- CFRU College Royal 2025 broadcast! | existing export description
    (964401, 'cfru', 'cfru-cfru-college-royal-2025-broadcast', 'Live radio coverage and guided tours from the University of Guelph''s College Royal weekend.', NULL),
    -- The Bill & Jesse King Show | existing export description
    (967161, 'ciut', 'ciut-the-bill-jesse-king-show', 'A conversational cultural magazine covering Toronto''s music, arts, film, television and entertainment scene, with interviews and local happenings.', NULL),
    -- Unknown Pleasures | existing export description
    (967173, 'ciut', 'ciut-unknown-pleasures', 'An irreverent exploration of punk, post-punk and subversive underground music, featuring Canadian artists, new releases, oddities and concert news.', NULL),
    -- The Saint Blameless Hour | existing export description
    (967186, 'ciut', 'ciut-the-saint-blameless-hour', 'An experimental electronic music show dedicated to digital remixes, sample manipulation and MIDI-based creations.', NULL),
    -- Mercedium Stretch | existing export description
    (967195, 'ciut', 'ciut-mercedium-stretch', 'Toronto musicians and creatives share personal stories and the music that inspires them.', NULL),
    -- Eclectica | existing export description
    (967215, 'ciut', 'ciut-eclectica', 'A wide-ranging musical mix spanning rock, jazz, folk, classical, experimental, global sounds, electronic music, hip-hop and spoken word.', NULL),
    -- The Drill Squad | existing export description
    (967217, 'ciut', 'ciut-the-drill-squad', 'An upbeat hip-hop and DJ mixshow celebrating the genre''s traditions, related music styles and DJ culture.', NULL),
    -- Radio Recall | https://radiorecall.podbean.com/
    (967602, 'ciut', 'ciut-radio-recall', 'Conversations about the history of CIUT community radio, with guests sharing stories and behind-the-scenes discoveries.', 'https://radiorecall.podbean.com/'),
    -- The New Music Show | existing export description
    (967675, 'ciut', 'ciut-the-new-music-show', 'A student-hosted showcase of new music across genres, with commentary exploring the artists and their work.', NULL),
    -- altered by mom live on CFRU! | existing export description
    (973476, 'cfru', 'cfru-altered-by-mom-live-on-cfru', 'A live performance and interview with altered by mom, presented by the CFRU Live team.', NULL),
    -- Prrr live at CFRU! | existing export description
    (1007903, 'cfru', 'cfru-prrr-live-at-cfru', 'A CFRU Live performance listed as PRRR; the archived description does not consistently identify the performer.', NULL),
    -- Silks live at CFRU! | existing export description
    (1029629, 'cfru', 'cfru-silks-live-at-cfru', 'A live performance and conversation with Silks, presented by the CFRU Live team.', NULL),
    -- Bursting the Bubble | https://ckut.ca/playlists/TM
    (1048588, 'ckut', 'ckut-bursting-the-bubble', 'A morning magazine featuring alternative music selections, arts and culture reporting and interviews.', NULL),
    -- Migrant Nation | existing export description
    (1048596, 'ckut', 'ckut-migrant-nation', 'Analysis of current news and issues affecting migrants, expert interviews, practical information about health and civic participation, and migrant-themed music.', NULL),
    -- Dykes on Mykes | existing export description
    (1048597, 'ckut', 'ckut-dykes-on-mykes', 'English-language community radio for lesbian and queer women in Montreal.', NULL),
    -- Radio QPIRG | existing export description
    (1048598, 'ckut', 'ckut-radio-qpirg', 'Projects and perspectives from student-led groups working on social and environmental justice.', NULL),
    -- Jewish Heretics | https://www.winchevskycentre.org/united-jewish-peoples-order/jewish-heretics/
    (1048600, 'ckut', 'ckut-jewish-heretics', 'Conversations with artists, activists and intellectuals who explore Jewish identity, culture and community from unconventional perspectives.', NULL),
    -- Sticky Icky Reaggae Mix | existing export description
    (1069859, 'ciut', 'ciut-sticky-icky-reaggae-mix', 'A global reggae mixtape spanning dub, dancehall, rocksteady and roots reggae.', NULL),
    -- CFRU Election Night Coverage! | existing export description
    (1103754, 'cfru', 'cfru-cfru-election-night-coverage', 'Live coverage of Canada''s 45th federal election from CFRU.', NULL),
    -- 2PM Again | existing export description
    (1104032, 'ciut', 'ciut-2pm-again', 'A vibrant, discovery-oriented selection of indie, rock and alternative music with an edgy sensibility.', NULL),
    -- Bonnie Trash live at CFRU! | existing export description
    (1116031, 'cfru', 'cfru-bonnie-trash-live-at-cfru', 'A live performance and interview with Bonnie Trash recorded at CFRU''s University of Guelph studios.', NULL),
    -- bodywaltzing live at CFRU! | existing export description
    (1117191, 'cfru', 'cfru-bodywaltzing-live-at-cfru', 'A live performance by bodywaltzing, presented by CFRU Live.', NULL),
    -- CFRU Drone Day 2025! | existing export description
    (1119862, 'cfru', 'cfru-cfru-drone-day-2025', 'A special exploration of drone music commemorating Drone Day, hosted by Nicholas Cooper.', NULL),
    -- Apples live at CFRU! | existing export description
    (1126255, 'cfru', 'cfru-apples-live-at-cfru', 'A live performance by Apples, presented by the CFRU Live team.', NULL),
    -- The Modulus | existing export description
    (1126312, 'ciut', 'ciut-the-modulus', 'An eclectic showcase highlighting smaller artists, musical outsiders and groups underrepresented in mainstream music.', NULL),
    -- CFRU Live from the Guelph & District Multicultural Festival! | existing export description
    (1126396, 'cfru', 'cfru-cfru-live-from-the-guelph-district-multicultural-festival', 'Live radio coverage from the Guelph and District Multicultural Festival at Riverside Park.', NULL),
    -- Luge live at CFRU! | existing export description
    (1126983, 'cfru', 'cfru-luge-live-at-cfru', 'A live performance by Luge, hosted by the CFRU Live team.', NULL),
    -- Summer Solstice Shindig! | existing export description
    (1126985, 'cfru', 'cfru-summer-solstice-shindig', 'Live radio coverage of the Summer Solstice Shindig in downtown Guelph.', NULL),
    -- Forged Reigns live at CFRU! | existing export description
    (1146055, 'cfru', 'cfru-forged-reigns-live-at-cfru', 'A live studio performance by Forged Reigns, hosted by CFRU Live.', NULL),
    -- Panacea | existing export description
    (1228143, 'ckut', 'ckut-panacea', 'Open discussions about lived experiences of mental illness, mental health literacy and reducing stigma, alongside music.', NULL),
    -- The Afro Alte Show | existing export description
    (1239628, 'ciut', 'ciut-the-afro-alte-show', 'Groove-oriented African alternative music centered on the alté scene, with eclectic contemporary beats.', NULL),
    -- Afta Hill live at CFRU! | existing export description
    (1239660, 'cfru', 'cfru-afta-hill-live-at-cfru', 'A live performance and interview with Afta Hill at CFRU.', NULL),
    -- Rhizomatic | existing export description
    (1239730, 'ckut', 'ckut-rhizomatic', 'Carefully selected, boundary-crossing music with an adventurous approach to both radio and the dancefloor.', NULL),
    -- Mayor Mcca Live at CFRU! | existing export description
    (1245292, 'cfru', 'cfru-mayor-mcca-live-at-cfru', 'A live performance and interview with Mayor McCa at CFRU.', NULL),
    -- CFRU Live from the Guelph Jazz Festival! | existing export description
    (1245804, 'cfru', 'cfru-cfru-live-from-the-guelph-jazz-festival', 'Live jazz performances and coverage from the Guelph Jazz Festival at the Royal City Mission.', NULL),
    -- Off The Record | existing export description
    (1252418, 'cfru', 'cfru-off-the-record', 'A music discovery show that explores lesser-known album tracks and underappreciated songs by familiar popular artists rather than their biggest hits.', NULL),
    -- Bike the Night 2025! | existing export description
    (1252424, 'cfru', 'cfru-bike-the-night-2025', 'A live broadcast from downtown Guelph''s Bike the Night event.', NULL),
    -- The Lifers live at CFRU! | existing export description
    (1257734, 'cfru', 'cfru-the-lifers-live-at-cfru', 'A live performance and interview with The Lifers at CFRU.', NULL),
    -- Pride in the Park 2025 | existing export description
    (1272555, 'cfru', 'cfru-pride-in-the-park-2025', 'Interviews recorded during Guelph''s annual Pride in the Park festival.', NULL),
    -- So Much Depends | existing export description
    (1272568, 'cfru', 'cfru-so-much-depends', 'An adventurous exploration of experimental jazz and improvised music, alongside ambient, folk, post-rock, classical and electronic sounds.', NULL),
    -- Island Breeze | existing export description
    (1299438, 'ciut', 'ciut-island-breeze', 'An energetic Caribbean soca programme mixing music, culture and regional news.', NULL),
    -- HistoriFact | existing export description
    (1337870, 'cfru', 'cfru-historifact', 'A history talk show taking deeper looks at notable people, monuments, events and lesser-known stories from around the globe.', NULL),
    -- Davy Drone\'s Twilight Music Hour | existing export description
    (1346589, 'ciut', 'ciut-davy-drone-s-twilight-music-hour', 'A modern music discovery programme exploring connections between older sounds and contemporary music.', NULL),
    -- Ocean Monument – CFRU Live session | existing export description
    (1376667, 'cfru', 'cfru-ocean-monument-cfru-live-session', 'A recorded live studio session by Ocean Monument at CFRU.', NULL),
    -- Tube Top live at CFRU! | existing export description
    (1402111, 'cfru', 'cfru-tube-top-live-at-cfru', 'A live performance by Tube Top at CFRU.', NULL),
    -- This Hour Has 175 BPM | existing export description
    (1405779, 'cfru', 'cfru-this-hour-has-175-bpm', 'Drum and bass from a wide range of subgenres, showcasing music from Canada and around the world.', NULL),
    -- Unmuted With Miss Trish and Svetlana | existing export description
    (1437297, 'ckut', 'ckut-unmuted-with-miss-trish-and-svetlana', 'Candid conversations between a married couple about relationships, mental health, healing, burnout, confidence, money and everyday life.', NULL),
    -- The Spellbook | existing export description
    (1476832, 'cfru', 'cfru-the-spellbook', 'Tabletop role-playing game reviews, interviews with game writers and developers, and in-depth conversations about the RPG hobby.', NULL),
    -- NiYghTE FM | existing export description
    (1476841, 'cfru', 'cfru-niyghte-fm', 'A selection of music from CFRU''s newest library additions, presented under the NiYghTE FM name.', NULL),
    -- Electrophonic Tonic (The Best Stuff You Haven’t Heard) | https://www.westendphoenix.com/stories/signal-boosters-ciut-fm
    (1485057, 'ciut', 'ciut-electrophonic-tonic-the-best-stuff-you-havent-heard', 'A music discovery programme featuring overlooked recordings and unsigned local artists, including shoegaze and dream pop.', NULL),
    -- Beverly Glenn Copeland live from Kazoo 2018! | existing export description
    (1521592, 'cfru', 'cfru-beverly-glenn-copeland-live-from-kazoo-2018', 'An archived live performance by Beverly Glenn-Copeland from the 2018 Kazoo festival, presented in recognition of International Transgender Day of Visibility.', NULL),
    -- Ace of Wands live at CFRU! | existing export description
    (1538405, 'cfru', 'cfru-ace-of-wands-live-at-cfru', 'A live performance and interview with Ace of Wands, hosted by the CFRU Live team.', NULL),
    -- Blinded By Science: The AI Chronicles | existing export description
    (1550517, 'ciut', 'ciut-blinded-by-science-the-ai-chronicles', 'An accessible talk programme explaining and demystifying artificial intelligence.', NULL),
    -- Bounce in the Bunker | existing export description
    (1558044, 'ciut', 'ciut-bounce-in-the-bunker', 'A hypnotic, welcoming electronic music mix including minimal techno, booty music, ragga jungle and jersey tech.', NULL),
    -- TURNOUT Radio | existing export description
    (1560364, 'ciut', 'ciut-turnout-radio', 'An in-depth spoken-word programme exploring dance news, history, creative practices and individual stories in and beyond performance.', NULL),
    -- Satisfied | existing export description
    (1560366, 'ciut', 'ciut-satisfied', 'A sensual, intimate music selection with a playful, bedroom-oriented mood.', NULL),
    -- Sonic Sancocho | existing export description
    (1560368, 'ciut', 'ciut-sonic-sancocho', 'A journey through Latin American music across regions and decades, from the 1940s to contemporary releases.', NULL),
    -- Subject to Change | existing export description
    (1560370, 'ciut', 'ciut-subject-to-change', 'A curated late-night music mix designed to be uplifting.', NULL),
    -- Positive Vibez | existing export description
    (1560379, 'ciut', 'ciut-positive-vibez', 'Reggae, African and Caribbean music with an emphasis on Canadian artists, followed by community event announcements and interviews.', NULL),
    -- Out on the Weekend | existing export description
    (1560383, 'ciut', 'ciut-out-on-the-weekend', 'A thoughtful, genre-spanning music programme connecting old favourites, discoveries and the stories within songs.', NULL),
    -- Music At Midnight | existing export description
    (1560385, 'ciut', 'ciut-music-at-midnight', 'An open-format late-night selection of music across genres.', NULL),
    -- Outlaw Wax | existing export description
    (1560387, 'ciut', 'ciut-outlaw-wax', 'A genre-spanning music discovery programme highlighting overlooked artists and their contributions to mainstream music.', NULL),
    -- Lover\'s Rotation | existing export description
    (1560395, 'ciut', 'ciut-lover-s-rotation', 'A gentle blend of Afrobeats and R&B showcasing softer music from the Black diaspora and beyond.', NULL),
    -- Kingston Town | existing export description
    (1560401, 'ciut', 'ciut-kingston-town', 'An exploration of Jamaican music alongside the styles that influenced it and the sounds it inspired.', NULL),
    -- Urban Indigenous Radio [ARCHIVED] | https://ckut.ca/playlists/UI
    (1560435, 'ckut', 'ckut-urban-indigenous-radio-archived', 'An archived community program featuring news and stories from Indigenous people across Canada living in Montreal.', NULL),
    -- Rez Rock Radio | existing export description
    (1560442, 'ckut', 'ckut-rez-rock-radio', 'Rare country and rock-and-roll recordings by Native American artists, selected from personal and station archives.', NULL),
    -- Words and Culture [ARCHIVED] | existing export description
    (1560443, 'ckut', 'ckut-words-and-culture-archived', 'Indigenous language and knowledge keepers in conversation, alongside music by Indigenous artists, in a series made by Indigenous producers, hosts and guests.', NULL),
    -- Nipivut [ARCHIVED] | https://www.isuma.tv/hai/nipivut-our-voice-montreal-inuit-radio
    (1560444, 'ckut', 'ckut-nipivut-archived', 'An archived Inuit community show from Montreal, combining community news, interviews, language education and Inuit music, primarily in Inuktitut.', 'https://soundcloud.com/nipivut'),
    -- Indigiqueer The Space [ARCHIVED] | https://ckut.ca/playlists/IQ
    (1560445, 'ckut', 'ckut-indigiqueer-the-space-archived', 'A short youth-produced series exploring Indigenous and queer experiences, feminism, mental health and community issues through conversation and music.', NULL),
    -- knots | existing export description
    (1560446, 'ckut', 'ckut-knots', 'Conversations exploring Pan-Asian cultures, histories and lived experience through their interconnected relationships.', NULL),
    -- Radio Free Palestine | existing export description
    (1560447, 'ckut', 'ckut-radio-free-palestine', 'An annual international broadcast commemorating the Nakba and examining Palestinian displacement and occupation.', NULL),
    -- A Day to Listen | https://www.bellmedia.ca/the-lede/press/radio-broadcasters-across-canada-unite-to-amplify-indigenous-voices-for-a-day-to-listen-on-september-30/
    (1560448, 'ckut', 'ckut-a-day-to-listen', 'An annual national broadcast featuring Indigenous voices, stories and conversations about residential schools and reconciliation in Canada.', 'https://adaytolisten.ca/'),
    -- Making Contact | https://makingcontactradio.org/2026/07/pacifica-foundation-to-continue-the-legacy-of-making-contact/
    (1560449, 'ckut', 'ckut-making-contact', 'Independent audio journalism and interviews examining environmental, labour, economic, political, health and racial justice issues through marginalized communities'' experiences.', 'https://makingcontactradio.org/'),
    -- Mi Chante [ARCHIVED] | existing export description
    (1560451, 'ckut', 'ckut-mi-chante-archived', 'Archived arts and culture news linking Montreal''s Latin American and Spanish-speaking communities with cultural life in their places of origin.', NULL),
    -- Radio LVM: La Voz de los Migrantes [ARCHIVED] | existing export description
    (1560452, 'ckut', 'ckut-radio-lvm-la-voz-de-los-migrantes-archived', 'Archived Spanish-language community magazine for newcomers, asylum seekers and migrants with precarious status in Canada.', NULL),
    -- Treyf [ARCHIVED] | existing export description
    (1560455, 'ckut', 'ckut-treyf-archived', 'An archived anarchist Jewish podcast discussing radical left politics, history and viewpoints often excluded from mainstream Jewish spaces.', NULL),
    -- Universal Break (FKA Kool Runnings FKA Lunchtime Takeover) | existing export description
    (1560456, 'ckut', 'ckut-universal-break-fka-kool-runnings-fka-lunchtime-takeover', 'A dancefloor-oriented blend of deep, Afro, classic and soulful house, nu-soul, future funk, amapiano, acid jazz and tropical rhythms, spanning influential artists and contemporary innovators.', NULL),
    -- Future Is Now [ARCHIVED] | existing export description
    (1560460, 'ckut', 'ckut-future-is-now-archived', 'An archived series telling the stories of artists and art projects working toward social change, with an emphasis on hopeful and inspiring examples.', NULL),
    -- What’s Up With Work Lately? [ARCHIVED] | existing export description
    (1560462, 'ckut', 'ckut-whats-up-with-work-lately-archived', 'Archived conversations about the youth employment landscape, affordability and Canadian economic barriers, especially for underserved young people.', NULL),
    -- Ask Miss Chris [ARCHIVED] | existing export description
    (1560465, 'ckut', 'ckut-ask-miss-chris-archived', 'Archived queer community radio featuring local queer and trans musicians, DJs and performers alongside listener calls.', NULL),
    -- All Kanien’kéha Radio [ARCHIVED] | existing export description
    (1560472, 'ckut', 'ckut-all-kanienkeha-radio-archived', 'Archived community radio originally broadcast by Reviving Kanehsatà:ke Radio, delivered entirely in the Mohawk language Kanien’kéha.', NULL),
    -- Gay & Grey Live [ARCHIVED] | existing export description
    (1560478, 'ckut', 'ckut-gay-grey-live-archived', 'Archived community programming centered on English-speaking LGBTQIA+ seniors in Montreal, mutual support, inclusion and well-being.', NULL),
    -- Anything Goes | existing export description
    (1560497, 'ckut', 'ckut-anything-goes', 'A half-hour program made by children, featuring their voices and ideas.', NULL),
    -- Pirate Bloc Radio [ARCHIVED] | existing export description
    (1560508, 'ckut', 'ckut-pirate-bloc-radio-archived', 'Archived programming about emerging digital and media art practices and the influence of technology on society.', NULL),
    -- Montreal Mosaic [ARCHIVED] | existing export description
    (1560519, 'ckut', 'ckut-montreal-mosaic-archived', 'Archived stories of newcomers to Montreal, Quebec and Canada exploring settlement, identity and belonging.', NULL),
    -- Off The Hour: The Avalanche [ARCHIVED] | existing export description
    (1560535, 'ckut', 'ckut-off-the-hour-the-avalanche-archived', 'An archived news and current affairs show centering disability justice.', NULL),
    -- In The Motherhood [ARCHIVED] | existing export description
    (1560538, 'ckut', 'ckut-in-the-motherhood-archived', 'Archived discussion of motherhood and parenting from a feminist viewpoint, with a Montreal focus.', NULL),
    -- ToutEs ou pantoute [ARCHIVED] | existing export description
    (1560539, 'ckut', 'ckut-toutes-ou-pantoute-archived', 'Archived conversations examining personal, political and social topics from feminist, queer and interregional perspectives.', NULL),
    -- Amandla [ARCHIVED] | existing export description
    (1560540, 'ckut', 'ckut-amandla-archived', 'Archived African current affairs coverage and analysis that looks beyond mainstream headlines across the continent.', NULL),
    -- The New Spins Library [ARCHIVED] | existing export description
    (1560564, 'ckut', 'ckut-the-new-spins-library-archived', 'Archived music discoveries, interviews and arts, news and culture features.', NULL),
    -- All Things Campus | existing export description
    (1560580, 'ckut', 'ckut-all-things-campus', 'McGill student perspectives on campus events, local news, culture and student life.', NULL),
    -- signal drop! | https://assets.zyrosite.com/fLuHVoYxtmlKgnDq/net-20—-09102026reprint-vVGqdc4n6ZAWteyA.pdf#page=9
    (1561636, 'cfru', 'cfru-signal-drop', 'A local culture programme highlighting events happening around Guelph.', NULL),
    -- Ted Warren Drum Stories, Percussion Unmonitored | existing export description
    (1561637, 'cfru', 'cfru-ted-warren-drum-stories-percussion-unmonitored', 'A live percussion performance and interview with drummer Ted Warren, hosted by Roberto Verì.', NULL),
    -- Cowboy Medicine live at CFRU! | existing export description
    (1568205, 'cfru', 'cfru-cowboy-medicine-live-at-cfru', 'A live studio performance and interview with Cowboy Medicine.', NULL),
    -- Off The Hour: Unfit To Print [ARCHIVED] | existing export description
    (1576472, 'ckut', 'ckut-off-the-hour-unfit-to-print-archived', 'Archived independent news programming from CKUT and volunteer journalists with The McGill Daily.', NULL),
    -- CIUT Community News | existing export description
    (1578401, 'ciut', 'ciut-ciut-community-news', 'Local news and discussion about Toronto and the University of Toronto community.', NULL),
    -- The Mixtape | existing export description
    (1592901, 'cfru', 'cfru-the-mixtape', 'Casual discussion and commentary on Canadian music, featuring new bands and interviews with emerging artists.', NULL),
    -- Under The Radar | existing export description
    (1592916, 'cfru', 'cfru-under-the-radar', 'A local music discovery show focusing on Guelph artists, new releases, hidden gems and conversations about their creative processes and upcoming performances.', NULL),
    -- The Modern Beatnik | existing export description
    (1594397, 'ciut', 'ciut-the-modern-beatnik', 'A guest-led mix of music and poetry paired with interviews about the guest''s life and listening passions.', NULL),
    -- Off the Hour: Sounds of Resistance | existing export description
    (1596988, 'ckut', 'ckut-off-the-hour-sounds-of-resistance', 'News and commentary from a liberation-focused perspective, hosted by Samaa Elibyari.', NULL),
    -- Off The Hour | existing export description
    (1596989, 'ckut', 'ckut-off-the-hour', 'Community-focused news reports written and produced by CKUT''s volunteer news collective.', NULL),
    -- National Day for Truth and Reconciliation Special Programming | existing export description
    (1596991, 'ckut', 'ckut-national-day-for-truth-and-reconciliation-special-programming', 'Special national programming focused on Truth and Reconciliation in Canada.', NULL),
    -- Girl, Uninterrupted (fka Girls Meet World) | existing export description
    (1597011, 'ckut', 'ckut-girl-uninterrupted-fka-girls-meet-world', 'Discussion of politics, women''s experiences and Gen Z culture, including online identity, cancel culture and digital access to knowledge.', NULL),
    -- Off The Hour: Friday News Collective [ARCHIVED] | existing export description
    (1597061, 'ckut', 'ckut-off-the-hour-friday-news-collective-archived', 'Archived news reports and discussions covering issues relevant to local communities.', NULL),
    -- Off The Hour: No Borders Media [ARCHIVED] | existing export description
    (1597088, 'ckut', 'ckut-off-the-hour-no-borders-media-archived', 'Archived voices and reports from migrant justice and Indigenous solidarity activism.', NULL),
    -- Cold Open | existing export description
    (1601192, 'cfru', 'cfru-cold-open', 'Candid conversations between people who are initially unfamiliar with one another, uncovering personal stories, ideas and unexpected connections.', NULL),
    -- Chair of Thoughts | existing export description
    (1601203, 'cfru', 'cfru-chair-of-thoughts', 'A morning show bringing a whimsical, reflective perspective to past and future events and ideas.', NULL),
    -- Empathy in Focus | existing export description
    (1601221, 'cfru', 'cfru-empathy-in-focus', 'Student-led conversations with special guests exploring challenging or unfamiliar topics through empathy, critical thinking and respectful discussion.', NULL),
    -- Guelph Municipal Election candidates debate – Ward 2 | existing export description
    (1601562, 'cfru', 'cfru-guelph-municipal-election-candidates-debate-ward-2', 'A recorded debate among candidates for Guelph City Council''s Ward 2.', NULL),
    -- Guelph municipal election candidates debate – Ward 5 | existing export description
    (1601563, 'cfru', 'cfru-guelph-municipal-election-candidates-debate-ward-5', 'A recorded debate among candidates for Guelph City Council''s Ward 5.', NULL),
    -- Fake Friends live at CFRU! | existing export description
    (1607517, 'cfru', 'cfru-fake-friends-live-at-cfru', 'A live performance and interview with Fake Friends at CFRU.', NULL),
    -- Guelph municipal election coverage! | existing export description
    (1608441, 'cfru', 'cfru-guelph-municipal-election-coverage', 'Live election-night coverage of the Guelph municipal election.', NULL),
    -- jiaqing wilson-yang and Steven Lambke play songs of Richard Laviolette | existing export description
    (1610707, 'cfru', 'cfru-jiaqing-wilson-yang-and-steven-lambke-play-songs-of-richard-laviolette', 'A live musical tribute to songwriter Richard Laviolette, featuring performances of his songs and conversation with jiaqing wilson-yang and Steven Lambke.', NULL),
    -- CFRU Chart Show | existing export description
    (1616674, 'cfru', 'cfru-cfru-chart-show', 'A selection of music from CFRU''s ten most popular charting albums of the week.', NULL),
    -- Sook-Yin Lee & Swamp Magic interview! | existing export description
    (1620500, 'cfru', 'cfru-sook-yin-lee-swamp-magic-interview', 'An interview with Sook-Yin Lee and Swamp Magic at CFRU.', NULL),
    -- Kirby’s Fairy Tales | existing export description
    (1636380, 'cfru', 'cfru-kirbys-fairy-tales', 'A midnight music show combining brand-new releases and vintage recordings.', NULL),
    -- CityFolk Sessions | existing export description
    (1637924, 'ciut', 'ciut-cityfolk-sessions', 'A showcase of fresh folk and Americana music, welcoming listener requests.', NULL),
    -- Everything Everywhere | existing export description
    (1638815, 'cjlo', 'cjlo-everything-everywhere', 'An eclectic, theme-driven exploration of music across genres, with an ethnographic perspective on each week''s selections.', NULL),
    -- The Gigi Brown Experience | existing export description
    (1638816, 'cjlo', 'cjlo-the-gigi-brown-experience', 'A playful, welcoming pop-focused music show exploring the lasting impact of pop songs, hosted by Gigi Brown.', NULL),
    -- Bikini Brrroadcast | existing export description
    (1639137, 'cjlo', 'cjlo-bikini-brrroadcast', 'Women-led alternative rock, indietronica, twee pop and riot grrrl, with a noisy indie edge.', NULL),
    -- Patch Notes | existing export description
    (1639138, 'cjlo', 'cjlo-patch-notes', 'Underground indie electronic music, focusing on new developments in the genre and artists pushing its boundaries.', NULL),
    -- Weirdo Rippers | existing export description
    (1639139, 'cjlo', 'cjlo-weirdo-rippers', 'An adventurous underground music show dedicated to strange, abrasive sounds outside the mainstream.', NULL),
    -- On The Right Track | existing export description
    (1639140, 'cjlo', 'cjlo-on-the-right-track', 'A genre-by-genre exploration of electronic dance music, covering its origins, cultures, artists and local live events.', NULL),
    -- Eldest Daughter | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639141, 'cjlo', 'cjlo-eldest-daughter', 'An alternative rock and rock music programme hosted by Mercades.', NULL),
    -- Queer Chaos | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639142, 'cjlo', 'cjlo-queer-chaos', 'A queer-themed talk programme hosted by Garry and Emelie.', NULL),
    -- on an evening | existing export description
    (1639143, 'cjlo', 'cjlo-on-an-evening', 'A hypnotic late-night mix spanning alternative R&B, neo-soul, trip-hop, downtempo, dream pop and atmospheric art rock.', NULL),
    -- Towards A Common Horizon | existing export description
    (1639144, 'cjlo', 'cjlo-towards-a-common-horizon', 'A Montreal-based political discussion show linking climate action, affordability and economic inequality, with an organizing and solutions-oriented perspective.', NULL),
    -- North-South Hockey | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639145, 'cjlo', 'cjlo-north-south-hockey', 'A talk show focused on hockey, hosted by Avery and Will.', NULL),
    -- The Waxing Gibbous | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639146, 'cjlo', 'cjlo-the-waxing-gibbous', 'A rock and alternative music programme hosted by Béatrice.', NULL),
    -- Sonic Lit: A SpokenWeb Radio Show | existing export description
    (1639147, 'cjlo', 'cjlo-sonic-lit-a-spokenweb-radio-show', 'A literary radio show drawing on historic and contemporary recordings of spoken literature, from quiet readings to expressive performances.', NULL),
    -- Grade A Explosives | existing export description
    (1639148, 'cjlo', 'cjlo-grade-a-explosives', 'A lively heavy-music mix of metal, rock and punk, with occasional excursions into electronic music and hip-hop.', NULL),
    -- Chi and Ri | https://www.instagram.com/2girlsontheradio/
    (1639149, 'cjlo', 'cjlo-chi-and-ri', 'A friendly, conversational music show centered on global and Montreal R&B and hip-hop, with indie rock, house, pop and jazz in the mix.', 'https://www.instagram.com/2girlsontheradio/'),
    -- There\'s a Synth in the House | existing export description
    (1639150, 'cjlo', 'cjlo-there-s-a-synth-in-the-house', 'An exploration of synthesizer-driven music across styles, including ambient soundtracks, upbeat rock and drum and bass.', NULL),
    -- Dreamscapes | existing export description
    (1639151, 'cjlo', 'cjlo-dreamscapes', 'A whimsical blend of dream interpretation, music inspired by listener-submitted dreams, interviews with artists and moon-related observations.', NULL),
    -- Ashes to Ashes | existing export description
    (1639152, 'cjlo', 'cjlo-ashes-to-ashes', 'Contemporary pop in all its forms, from synth-pop and electropop to ambient pop, with artist interviews and live performances.', NULL),
    -- Revolution 33 1/3 | existing export description
    (1639153, 'cjlo', 'cjlo-revolution-33-1-3', 'Themed selections of old-school roots, rock and reggae.', NULL),
    -- Plebeian Pleasures | existing export description
    (1639154, 'cjlo', 'cjlo-plebeian-pleasures', 'An eclectic music discovery show featuring indie rock, electronic music and occasional metal, with French- and English-language Montreal artists and local concert tips.', NULL),
    -- Best of the West | existing export description
    (1639155, 'cjlo', 'cjlo-best-of-the-west', 'Folk-leaning pop and rock from western Canadian artists, alongside commentary on news and life in the region.', NULL),
    -- Yeti Dreams | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639156, 'cjlo', 'cjlo-yeti-dreams', 'A rock and alternative music show with an offbeat, imaginative premise.', NULL),
    -- Necromantik | existing export description
    (1639157, 'cjlo', 'cjlo-necromantik', 'An open-ended underground mix of metal, industrial, noise, goth rock, 1980s sounds and atmospheric music, with local artists.', NULL),
    -- Colours That Can\'t Be Seen | existing export description
    (1639158, 'cjlo', 'cjlo-colours-that-can-t-be-seen', 'A genre-crossing world of funky jazz, progressive rock and unusual atmospheric beats, with a playful, energetic approach.', NULL),
    -- Y2K Bunker | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639159, 'cjlo', 'cjlo-y2k-bunker', 'A rock and alternative music show with a playful presentation.', NULL),
    -- Diggin\' In The Crates | existing export description
    (1639160, 'cjlo', 'cjlo-diggin-in-the-crates', 'Past and present hip-hop, exploring regional styles, recurring themes and discussion of the culture and communities behind the music.', NULL),
    -- No Rock \'n\' Roll Fun | existing export description
    (1639161, 'cjlo', 'cjlo-no-rock-n-roll-fun', 'Punk, garage rock, power pop and experimental music, with an emphasis on unusual musical discoveries.', NULL),
    -- The Death Metal Disco Show | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639162, 'cjlo', 'cjlo-the-death-metal-disco-show', 'An electronic music programme with a playful genre-crossing title.', NULL),
    -- Plus1 | existing export description
    (1639163, 'cjlo', 'cjlo-plus1', 'A guide to Montreal''s live music scene, highlighting upcoming shows and local events.', NULL),
    -- Eastern Passage | existing export description
    (1639164, 'cjlo', 'cjlo-eastern-passage', 'Music from Canada''s East Coast, past and present, with a nostalgic appreciation of the region.', NULL),
    -- The Belldog | existing export description
    (1639165, 'cjlo', 'cjlo-the-belldog', 'A dreamy, eclectic mix of ambient, post-rock, dream pop, psychedelia, freak folk, lo-fi and krautrock.', NULL),
    -- BVST | existing export description
    (1639166, 'cjlo', 'cjlo-bvst', 'A rock and roll show that ranges across country, punk and metal, with local and international selections and a seasonally shifting mood.', NULL),
    -- Hallyu Central | existing export description
    (1639167, 'cjlo', 'cjlo-hallyu-central', 'A mix of K-pop, Korean hip-hop and Korean bands, blending classic favourites, emerging artists and Korean entertainment.', NULL),
    -- Fukubukuro | existing export description
    (1639168, 'cjlo', 'cjlo-fukubukuro', 'A surprise assortment of predominantly Japanese music, moving between serene, minimal and intense sounds across moods.', NULL),
    -- The Pressure Drop | existing export description
    (1639169, 'cjlo', 'cjlo-the-pressure-drop', 'New music from around the world across genres, with interviews about the music industry, roundtable discussions and occasional live performances.', NULL),
    -- World Beat News | existing export description
    (1639170, 'cjlo', 'cjlo-world-beat-news', 'New Canadian world beat music alongside news and information, with a varied alternative to conventional news and music radio.', NULL),
    -- Femme AM | existing export description
    (1639171, 'cjlo', 'cjlo-femme-am', 'Feminist talk radio run by CJLO''s Women''s+ Collective, exploring issues affecting women and gender minorities and broadening community radio participation.', NULL),
    -- The Limelight | existing export description
    (1639172, 'cjlo', 'cjlo-the-limelight', 'Underground hip-hop, with selections from American, Canadian and Montreal artists.', NULL),
    -- Dirty Work | existing export description
    (1639173, 'cjlo', 'cjlo-dirty-work', 'New and classic underground music across genres, artist interviews and studio performances, delivered with irreverent commentary and playful features.', NULL),
    -- Techno Snob | https://www.instagram.com/technosnob.1690/
    (1639174, 'cjlo', 'cjlo-techno-snob', 'New and older rave-oriented electronic music spanning techno, acid house and psytrance.', 'https://www.instagram.com/technosnob.1690/'),
    -- Jazz & Juice | existing export description
    (1639175, 'cjlo', 'cjlo-jazz-juice', 'Jazz alongside interviews, debates and critical left-wing discussions of politics, pop culture and current events.', NULL),
    -- Feel Good Hit of the Summer | https://www.facebook.com/CJLOFeelGoodHit
    (1639176, 'cjlo', 'cjlo-feel-good-hit-of-the-summer', 'A broad showcase of Montreal''s indie music scene, from punk and shoegaze to electropop, hip-hop and metal, with concert news and new releases.', 'https://www.facebook.com/CJLOFeelGoodHit'),
    -- Flat Cola Presents | existing export description
    (1639177, 'cjlo', 'cjlo-flat-cola-presents', 'An eclectic club and electronic music programme spanning house, techno, bass, drum and bass, ambient, hip-hop and global music, with guest appearances and interviews.', NULL),
    -- Hooked On Sonics | existing export description
    (1639178, 'cjlo', 'cjlo-hooked-on-sonics', 'New underground guitar music including indie rock, post-punk, power pop, shoegaze, math rock and post-hardcore, with local Canadian talent and interviews.', NULL),
    -- Friday Franco Show | existing export description
    (1639179, 'cjlo', 'cjlo-friday-franco-show', 'A French-language showcase of Quebec music and interviews with Montreal bands.', NULL),
    -- Anatomy of Caribbean Music | existing export description
    (1639180, 'cjlo', 'cjlo-anatomy-of-caribbean-music', 'A music and discussion show tracing Caribbean genres such as calypso, reggae and kompa, their African and Latin American connections, and interviews with Montreal musicians.', NULL),
    -- The CJLO Sessions Special | existing export description
    (1639181, 'cjlo', 'cjlo-the-cjlo-sessions-special', 'Live and archival studio sessions featuring local and touring artists across genres, with interviews and music selections.', NULL),
    -- Café, s’il vous plaît! | existing export description
    (1639182, 'cjlo', 'cjlo-cafe-sil-vous-plait', 'A mellow morning selection exploring the roots of popular music.', NULL),
    -- Mellow Dramatic | existing export description
    (1639183, 'cjlo', 'cjlo-mellow-dramatic', 'Dreamy, introspective music exploring emotion and experience, with discoveries from across genres and decades.', NULL),
    -- Advice By The Fireplace | existing export description
    (1639184, 'cjlo', 'cjlo-advice-by-the-fireplace', 'A cozy, humorous talk show where Montreal comedians answer real advice letters and tell stories from their own lives.', NULL),
    -- The Go-Go Radio Magic Show | existing export description
    (1639185, 'cjlo', 'cjlo-the-go-go-radio-magic-show', 'A spirited rock and roll mix of garage rock, psychedelia, soul and blues.', NULL),
    -- The Groove Master\'s Hour | existing export description
    (1639186, 'cjlo', 'cjlo-the-groove-master-s-hour', 'A showcase of new and cutting-edge contemporary music, with no particular genre specified.', NULL),
    -- My Private He.B.G.B.s | existing export description
    (1639187, 'cjlo', 'cjlo-my-private-he-b-g-b-s', 'A rollicking mix of hillbilly, country, bluegrass, garage rock and blues.', NULL),
    -- The Live Wire Show | existing export description
    (1639188, 'cjlo', 'cjlo-the-live-wire-show', 'Lively music and conversation from the English- and Creole-speaking Caribbean.', NULL),
    -- Caribbean Callaloo | existing export description
    (1639189, 'cjlo', 'cjlo-caribbean-callaloo', 'Upbeat Caribbean music spanning English-, French-, Spanish- and Dutch-speaking islands, with updates on Montreal and Caribbean events.', NULL),
    -- The Iron Club | existing export description
    (1639190, 'cjlo', 'cjlo-the-iron-club', 'Loud, heavy underground metal and discussion of its many styles, with a humorous, irreverent approach.', NULL),
    -- Superconnected | existing export description
    (1639191, 'cjlo', 'cjlo-superconnected', 'An eclectic mix of older favourites, new releases and live requests, with personal commentary.', NULL),
    -- Hidden Gems | existing export description
    (1639192, 'cjlo', 'cjlo-hidden-gems', 'A genre-spanning discovery show centered on overlooked Canadian music, including Indigenous artists, rural musicians and Francophones outside Quebec, exploring identity and storytelling.', NULL),
    -- NoetheKulcha | existing export description
    (1639193, 'cjlo', 'cjlo-noethekulcha', 'A high-energy urban and dance music mix featuring hip-hop, trap, South African house, amapiano, Afrobeat, dancehall, UK garage and Jersey club, with local artists and reflective discussions.', NULL),
    -- The Last Stop | existing export description
    (1639194, 'cjlo', 'cjlo-the-last-stop', 'An artsy, eclectic mix of new Canadian music and earlier artists.', NULL),
    -- Cinema Smackdown | existing export description
    (1639195, 'cjlo', 'cjlo-cinema-smackdown', 'A lively film discussion and criticism show covering recent blockbusters and obscure independent movies across cinema history, with candid and sometimes conflicting opinions.', NULL),
    -- the castle | existing export description
    (1639196, 'cjlo', 'cjlo-the-castle', 'A rule-breaking music show blending garage, grunge, glitter and glitch with a futuristic and gender-expansive sensibility.', NULL),
    -- Champions of the Local Scene | existing export description
    (1639197, 'cjlo', 'cjlo-champions-of-the-local-scene', 'A Montreal community variety show featuring local musicians, artists, organizations and personalities through interviews, live sessions and news.', NULL),
    -- The Alley | existing export description
    (1639198, 'cjlo', 'cjlo-the-alley', 'Folk, indie and alternative country, highlighting fresh Montreal releases and lesser-known older recordings.', NULL),
    -- Cadenza Montreal | existing export description
    (1639199, 'cjlo', 'cjlo-cadenza-montreal', 'Interviews with musicians, conductors and composers about upcoming Montreal classical music concerts.', NULL),
    -- Maiden Voyage | existing export description
    (1639200, 'cjlo', 'cjlo-maiden-voyage', 'An introspective mix of indie rock, dream pop, folk rock and R&B, emphasizing women artists and emerging talent, with occasional interviews and performances.', NULL),
    -- Comfy Cabaret | existing export description
    (1639201, 'cjlo', 'cjlo-comfy-cabaret', 'A cozy music discovery show highlighting underrated artists in bedroom pop, indie pop and indie rock with relaxed conversation.', NULL),
    -- Dead Beats | https://www.instagram.com/deadbeatsradio/
    (1639202, 'cjlo', 'cjlo-dead-beats', 'An informal, spooky-themed mix of punk, emo, indie and alternative music with host commentary.', 'https://www.instagram.com/deadbeatsradio/'),
    -- Hyperception | existing export description
    (1639203, 'cjlo', 'cjlo-hyperception', 'A playful music and conversation show centered on hyperpop, with other styles mixed in.', NULL),
    -- Brave New Jams | existing export description
    (1639204, 'cjlo', 'cjlo-brave-new-jams', 'A jam-band showcase featuring improvisational, genre-crossing music rooted in rock, blues, bluegrass, funk, jazz and psychedelia.', NULL),
    -- The 514 | existing export description
    (1639205, 'cjlo', 'cjlo-the-514', 'A music show devoted to Montreal artists and sounds.', NULL),
    -- Northern Stagelights | existing export description
    (1639206, 'cjlo', 'cjlo-northern-stagelights', 'Canadian indie and alternative rock, spotlighting emerging bands from across the country alongside Canadian classics.', NULL),
    -- Modern Melodies | existing export description
    (1639207, 'cjlo', 'cjlo-modern-melodies', 'A music show spotlighting new tunes, hosted by Audrey.', NULL),
    -- The Get Up | existing export description
    (1639208, 'cjlo', 'cjlo-the-get-up', 'CJLO''s morning radio programme featuring news, weather, station updates and conversations with volunteers and staff.', NULL),
    -- Discordia | existing export description
    (1639209, 'cjlo', 'cjlo-discordia', 'A documentary-style exploration of over five decades of Concordia student activism, with historical context and interviews with activists past and present.', NULL),
    -- Something for the Mood | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639210, 'cjlo', 'cjlo-something-for-the-mood', 'A rock and alternative music programme hosted by Zoe.', NULL),
    -- No Boundaries | existing export description
    (1639211, 'cjlo', 'cjlo-no-boundaries', 'Carefully sequenced, genre-crossing playlists linking underground and mainstream music, from jazz and country to hip-hop and electronic experimentation.', NULL),
    -- Are We There Yet? | existing export description
    (1639212, 'cjlo', 'cjlo-are-we-there-yet', 'A themed musical journey each week mixing local favourites and obscure selections with personal commentary.', NULL),
    -- La Panamericana del Rock | existing export description
    (1639213, 'cjlo', 'cjlo-la-panamericana-del-rock', 'An exploration of Spanish-language rock and related music including progressive rock, ska, punk, folk and new wave, with an emphasis on emerging bands.', NULL),
    -- I Think You Might Like This | existing export description
    (1639214, 'cjlo', 'cjlo-i-think-you-might-like-this', 'A playful, themed music recommendation show that moves across genres.', NULL),
    -- Rhythmic Revolution | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639215, 'cjlo', 'cjlo-rhythmic-revolution', 'A hip-hop music programme hosted by Micaela.', NULL),
    -- The Spacious Astrology Playlist | existing export description
    (1639216, 'cjlo', 'cjlo-the-spacious-astrology-playlist', 'Music inspired by current astrological transits, mainly alternative folk, indie and alternative rock with excursions into other styles.', NULL),
    -- Stereo Field Trip | https://www.instagram.com/stereofieldtrip/
    (1639217, 'cjlo', 'cjlo-stereo-field-trip', 'Themed selections of emerging Canadian music, with each episode linking artists across genres and eras by a shared concept.', 'https://www.instagram.com/stereofieldtrip/'),
    -- Hittin\' All The Bases | existing export description
    (1639218, 'cjlo', 'cjlo-hittin-all-the-bases', 'A flexible, genre-spanning music selection alongside local concert, jam session and live music announcements.', NULL),
    -- Psychic Ceremony | existing export description
    (1639219, 'cjlo', 'cjlo-psychic-ceremony', 'An atmospheric, uncanny mix of darker ambient, rock and experimental sounds.', NULL),
    -- Voice of the Voiceless | existing export description
    (1639220, 'cjlo', 'cjlo-voice-of-the-voiceless', 'A cultural programme exploring Southwest Asian and North African identity, arts and heritage through Arab-Canadian students'' perspectives.', NULL),
    -- Code Switch | existing export description
    (1639223, 'cjlo', 'cjlo-code-switch', 'A community-focused variety show celebrating Black music and culture.', NULL),
    -- In The Garage | existing export description
    (1639224, 'cjlo', 'cjlo-in-the-garage', 'A conversational music discovery show with themed discussions, banter and selections spanning shoegaze, post-punk, indie and ambient music.', NULL),
    -- Charts & Crafts | existing export description
    (1639225, 'cjlo', 'cjlo-charts-crafts', 'A countdown of CJLO''s weekly top thirty charting records.', NULL),
    -- Afro Archives | https://www.instagram.com/afro.archivess/
    (1639226, 'cjlo', 'cjlo-afro-archives', 'A comparative showcase of African artists across genres including Afrohouse, jazz, alté and Afrobeat, with a spotlight on African artists in Canada.', 'https://www.instagram.com/afro.archivess/'),
    -- Eastern Promises | existing export description
    (1639228, 'cjlo', 'cjlo-eastern-promises', 'Atlantic Canadian music from across genres and eras, with music news, tour dates and regional cultural commentary.', NULL),
    -- LEKTOR DECODER | existing export description
    (1639229, 'cjlo', 'cjlo-lektor-decoder', 'Rock music linked to topical themes, paired with wry, offbeat humour.', NULL),
    -- Secondhand Sounds | existing export description
    (1639230, 'cjlo', 'cjlo-secondhand-sounds', 'Vintage music, especially from the 1980s, alongside modern music with a retro sound and relaxed conversations with friends.', NULL),
    -- Unheard Of | existing export description
    (1639231, 'cjlo', 'cjlo-unheard-of', 'A new-music discovery programme with frequent commentary about the selections.', NULL),
    -- The Come Up | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639232, 'cjlo', 'cjlo-the-come-up', 'A hip-hop music programme hosted by Matteo.', NULL),
    -- REVC | existing export description
    (1639233, 'cjlo', 'cjlo-revc', 'A lively, varied music selection based on current listening, ranging from rock to punk and dance grooves.', NULL),
    -- feminemix | https://www.cjlo.com/articles/news-friday-february-2nd-2018?q=shows%2Fthe-new-consonance
    (1639234, 'cjlo', 'cjlo-feminemix', 'An electronic music programme.', NULL),
    -- Electric Messiah | existing export description
    (1639235, 'cjlo', 'cjlo-electric-messiah', 'A metal music programme tracing the genre''s evolution and highlighting live events across Canada.', NULL),
    -- How Did We Get Here? | existing export description
    (1639236, 'cjlo', 'cjlo-how-did-we-get-here', 'A history-oriented music show exploring how particular recordings came to be, with a strong focus on hip-hop and occasional excursions into other genres.', NULL),
    -- Brave Little Emo Girl | existing export description
    (1639237, 'cjlo', 'cjlo-brave-little-emo-girl', 'Emo from different eras and styles, alongside similarly melancholic music.', NULL),
    -- Psychs In The Sixty | existing export description
    (1639238, 'cjlo', 'cjlo-psychs-in-the-sixty', 'A varied music show with an interest in psychedelic sounds and a broad range beyond them.', NULL),
    -- Bill\'s Country & Western Favourites | existing export description
    (1639239, 'cjlo', 'cjlo-bill-s-country-western-favourites', 'Classic country and western music, alongside selections by local artists.', NULL),
    -- Death of the Midrange | existing export description
    (1639240, 'cjlo', 'cjlo-death-of-the-midrange', 'A talk show dedicated to basketball.', NULL),
    -- The Tommy John Show | existing export description
    (1639241, 'cjlo', 'cjlo-the-tommy-john-show', 'A wide-ranging professional sports talk show discussing sports including football, hockey, baseball and basketball.', NULL),
    -- Past Tense | existing export description
    (1639242, 'cjlo', 'cjlo-past-tense', 'A guitar-driven mix of slowcore, post-hardcore, post-punk, post-rock, math rock, noise rock and shoegaze.', NULL),
    -- The Morning Set with Dave Dauterive | existing export description
    (1639244, 'wwoz', 'wwoz-the-morning-set-with-dave-dauterive', 'An upbeat morning jazz selection spanning big band, fusion, experimental jazz and new releases, alongside New Orleans, Brazilian and Afro-Cuban music and local community updates.', NULL),
    -- Hessle Audio | existing export description
    (1639251, 'rinse', 'rinse-hessle-audio', 'Fresh UK underground dance releases meet house, techno and experimental music in collections from the Hessle Audio label.', NULL),
    -- NIKS | existing export description
    (1639252, 'rinse', 'rinse-niks', 'Underground house and techno with emerging international guests, featuring unreleased, upcoming and classic records.', NULL),
    -- The Rhythm Room with Allan \"Alski\" Laskey | https://www.wwoz.org/blog/1248541
    (1639258, 'wwoz', 'wwoz-the-rhythm-room-with-allan-alski-laskey', 'Danceable, groove-oriented music with eclectic selections and rare vinyl finds.', NULL),
    -- The Sunday Morning Jazz Set with Mark Landesman | existing export description
    (1639273, 'wwoz', 'wwoz-the-sunday-morning-jazz-set-with-mark-landesman', 'Accessible, blues-inflected jazz and vocal jazz, drawing largely on late twentieth-century recordings with some contemporary artists.', NULL),
    -- What\'s New with Duane Williams | https://wwoz.org/blog/1238251
    (1639281, 'wwoz', 'wwoz-what-s-new-with-duane-williams', 'An eclectic exploration of recent releases from around the world across many musical styles, rather than a fixed genre format.', NULL),
    -- The Freaknologist Lunatique Show with David Kunian | https://www.wwoz.org/acts/freaknologist-lunatique; https://www.wwoz.org/programs/freaknologist-lunatique-show-with-david-kunian
    (1639299, 'wwoz', 'wwoz-the-freaknologist-lunatique-show-with-david-kunian', 'Eclectic, adventurous music drawing on lesser-heard records and favorites from the New Orleans music scene.', NULL),
    -- R& B Oldies with Rare On The Air | existing export description
    (1639306, 'wwoz', 'wwoz-r-b-oldies-with-rare-on-the-air', 'Classic 1950s and 1960s rhythm and blues, soul, rock and roll and Louisiana swamp pop, with an emphasis on older and rarer recordings.', NULL),
    -- Draw Fo with Slangston Hughes & Thelonious Kryptonite | https://test.wwoz.org/blog/1345401
    (1639308, 'wwoz', 'wwoz-draw-fo-with-slangston-hughes-thelonious-kryptonite', 'A showcase of New Orleans hip-hop featuring local artists and interviews, with coverage of the city''s independent music scene.', NULL),
    -- The Morning Set with Scott Borne | existing export description
    (1639310, 'wwoz', 'wwoz-the-morning-set-with-scott-borne', 'A morning selection of contemporary jazz with Scott Borne.', NULL),
    -- Jazz from Jax Brewery with Keith Hill | https://www.wwoz.org/schedule
    (1639314, 'wwoz', 'wwoz-jazz-from-jax-brewery-with-keith-hill', 'An afternoon jazz program hosted by Keith Hill.', NULL),
    -- Coffeetime | existing export description
    (1639326, 'wmbr', 'wmbr-coffeetime', 'Hard bop, bebop, cool and West Coast jazz, early and vocal jazz, with occasional film music, gospel and soul.', NULL),
    -- Songs in a Room | https://wmbr.mit.edu/cgi-bin/show?id=9591
    (1639327, 'wmbr', 'wmbr-songs-in-a-room', 'Thematically connected music selections arranged to tell a story through the relationships and contrasts between songs.', NULL),
    -- Leaves Turn Inside You | existing export description
    (1639329, 'wmbr', 'wmbr-leaves-turn-inside-you', 'Eclectic underground music mixing melodic pop, distortion and rhythmic experimentation with an expressive, uplifting streak.', NULL),
    -- Breakfast of Champions | existing export description
    (1639330, 'wmbr', 'wmbr-breakfast-of-champions', 'A lively morning mix combining pop, punk influences, atmospheric sounds, melancholy melodies and loud rock.', NULL),
    -- Late Risers\' Club | existing export description
    (1639331, 'wmbr', 'wmbr-late-risers-club', 'Punk rock to energize your morning.', NULL),
    -- Lost and Found | https://www.wmbr.org/cgi-bin/show?id=9059
    (1639332, 'wmbr', 'wmbr-lost-and-found', 'Record-collecting discoveries from the 1950s through the 1970s and beyond, including vintage rock, pop, soul, psychedelia and progressive rock.', NULL),
    -- This Musical Life | https://wmbr.mit.edu/cgi-bin/show?id=9586
    (1639333, 'wmbr', 'wmbr-this-musical-life', 'A different musical theme each episode, with songs linked by subjects, language or other unexpected connections.', NULL),
    -- Kurbaba | existing export description
    (1639334, 'wmbr', 'wmbr-kurbaba', 'An eclectic blend of downtempo electronic beats, jazz influences, soul and Americana.', NULL),
    -- The Pontoon Palace | existing export description
    (1639335, 'wmbr', 'wmbr-the-pontoon-palace', 'Adventurous crate-digging across folk, heavy rock, psychedelia, country, jazz and pop, with a playful spirit.', NULL),
    -- Troubadour | existing export description
    (1639336, 'wmbr', 'wmbr-troubadour', 'Traditional and contemporary roots music across folk, blues, bluegrass, jazz, reggae, rock and R&B, including local artists and songs about social justice.', NULL),
    -- Jazz Volcano | existing export description
    (1639337, 'wmbr', 'wmbr-jazz-volcano', 'Jazz centred on expressive vocal performances from established singers and classic jazz greats.', NULL),
    -- WMBR Nightly News | existing export description
    (1639338, 'wmbr', 'wmbr-wmbr-nightly-news', 'News and analysis centring underreported issues, marginalized communities and social change, with national reporting and coverage of Cambridge and Boston.', NULL),
    -- Radio Ninja | https://wmbr.org/cgi-bin/show?id=7537
    (1639339, 'wmbr', 'wmbr-radio-ninja', 'Electronic music across moods and styles, ranging from dark and atmospheric to soulful and upbeat, with dance and listening-oriented selections.', NULL),
    -- But God | existing export description
    (1639340, 'wmbr', 'wmbr-but-god', 'Christian music, Bible readings, prayer and conversations exploring Christian faith.', NULL),
    -- Sad Boys Soundbox | existing export description
    (1639341, 'wmbr', 'wmbr-sad-boys-soundbox', 'Hyperpop and electronic music with an experimental, icy atmosphere.', NULL),
    -- Meraviglioso! | https://wmbr.org/cgi-bin/show?id=9217
    (1639342, 'wmbr', 'wmbr-meraviglioso', 'Italian pop, rock, rap and classic singer-songwriters, with occasional commentary about Italian culture and language.', NULL),
    -- High Fidelity | https://wmbr.org/cgi-bin/show?id=9210
    (1639343, 'wmbr', 'wmbr-high-fidelity', 'Eclectic, personally selected music with a soulful focus and a disregard for genre boundaries.', NULL),
    -- Radio with a View | https://wmbr.mit.edu/cgi-bin/show?id=9326
    (1639344, 'wmbr', 'wmbr-radio-with-a-view', 'Interviews and music exploring economic democracy, human rights and alternative political and social ideas.', 'https://www.mixcloud.com/radiowithaview'),
    -- Treaty of Tordesillas | https://wmbr.org/cgi-bin/show?id=9456
    (1639345, 'wmbr', 'wmbr-treaty-of-tordesillas', 'Traditional, rock and electronic sounds from Latin America, with lively banter and music in various languages across the region.', NULL),
    -- Bleeps + Bloops | https://www.wmbr.org/cgi-bin/show?id=9039
    (1639346, 'wmbr', 'wmbr-bleeps-bloops', 'Machine-made music spanning electronic, hip-hop, pop and indie, with moods from quiet and reflective to playful.', NULL),
    -- Can of Worms | https://www.track-blaster.com/wmbr/playlist.php?id=61833
    (1639347, 'wmbr', 'wmbr-can-of-worms', 'A thematic music show exploring different versions and variations of the same songs, including folk and experimental interpretations.', NULL),
    -- Snapshots | existing export description
    (1639348, 'wmbr', 'wmbr-snapshots', 'Themed playlists evoking particular eras, places or moods, combining hits with less familiar tracks.', NULL),
    -- Background Music | existing export description
    (1639349, 'wmbr', 'wmbr-background-music', 'Subtle, listening-oriented electronic music with downtempo, jazz, funk, hip-hop and dub.', NULL),
    -- Compact Cassettes | existing export description
    (1639350, 'wmbr', 'wmbr-compact-cassettes', 'New musical discoveries from indie rock to Appalachian folk, alongside experiments with live radio storytelling.', NULL),
    -- Late for Morning | existing export description
    (1639351, 'wmbr', 'wmbr-late-for-morning', 'Nostalgic, emotionally charged post-hardcore from the early 2000s paired with contemporary artists.', NULL),
    -- Form and Void | existing export description
    (1639352, 'wmbr', 'wmbr-form-and-void', 'Continuous electronic mixes exploring different corners of techno, acid, house and electroclash.', NULL),
    -- ICT (Industrial Culture and Technology) | existing export description
    (1639353, 'wmbr', 'wmbr-ict-industrial-culture-and-technology', 'Industrial and electronic music exploring the relationship between the two genres and themes of technology.', NULL),
    -- Gorilla Got Me | existing export description
    (1639354, 'wmbr', 'wmbr-gorilla-got-me', 'Raw, energetic rock-and-roll from unconventional and rebellious artists, with an emphasis on dancing.', NULL),
    -- Mindblown | existing export description
    (1639355, 'wmbr', 'wmbr-mindblown', 'Carefully selected psychedelic, neo-psychedelic, avant-garde and experimental music.', NULL),
    -- Under the Sun | https://wmbr.org/cgi-bin/show?id=9217
    (1639356, 'wmbr', 'wmbr-under-the-sun', 'Themed music and commentary tracing musical similarities across different eras and genres.', NULL),
    -- Surf n\' Turf | existing export description
    (1639357, 'wmbr', 'wmbr-surf-n-turf', 'Surf rock, garage rock, jazz fusion and indie pop, particularly contemporary Boston sounds.', NULL),
    -- Sewersounds | https://wmbr.org/cgi-bin/show?eid=37057 | https://www.track-blaster.com/wmbr/playlist.php/web.mit.edu/playlist.php?id=61133
    (1639358, 'wmbr', 'wmbr-sewersounds', 'Genre-crossing electronic and underground dance music, ranging across electro, breakbeat and related club styles.', NULL),
    -- Vitamin Sneve | existing export description
    (1639359, 'wmbr', 'wmbr-vitamin-sneve', 'Colourful, energetic pop and electronic music with a playful edge.', NULL),
    -- Nonstop Ecstatic Screaming | existing export description
    (1639360, 'wmbr', 'wmbr-nonstop-ecstatic-screaming', 'Experimental sound art spanning drones, noise, unusual electronic textures and occasional rhythmic grooves.', NULL),
    -- Second Fiddle | existing export description
    (1639361, 'wmbr', 'wmbr-second-fiddle', 'Country music across a century of recordings, from bluegrass through the Bakersfield sound and beyond.', NULL),
    -- Sound Principles | existing export description
    (1639362, 'wmbr', 'wmbr-sound-principles', 'Contemporary jazz showcasing 21st-century recordings and performers.', NULL),
    -- Nebulosity | existing export description
    (1639363, 'wmbr', 'wmbr-nebulosity', 'An adventurous, ocean-inspired voyage through jazz, experimental rock, ambient and environmental field recordings from around the world.', NULL),
    -- Backwoods | existing export description
    (1639364, 'wmbr', 'wmbr-backwoods', 'Vintage rock-and-roll, country and western, and rhythm and blues.', NULL),
    -- 88 Rewound | existing export description
    (1639365, 'wmbr', 'wmbr-88-rewound', 'Recreations of historical radio charts from the US and elsewhere, featuring both hit songs and forgotten records from several decades ago.', NULL),
    -- King Ghidorah | https://www.track-blaster.com/wmbr/playlist.php?id=60707
    (1639366, 'wmbr', 'wmbr-king-ghidorah', 'Eclectic, request-friendly music, including genre-spanning dance selections and vinyl mixes.', NULL),
    -- Aural Fixation | existing export description
    (1639367, 'wmbr', 'wmbr-aural-fixation', 'Fuzzed-out guitars, garage, psychedelic rock, poppy punk and motorik grooves from the 1960s to new releases.', NULL),
    -- James Dean Death Car Experience | existing export description
    (1639368, 'wmbr', 'wmbr-james-dean-death-car-experience', 'An unpredictable underground music mix spanning indie pop, rock, shoegaze, psychedelia, punk and garage.', NULL),
    -- Backpacks and Magazines | existing export description
    (1639369, 'wmbr', 'wmbr-backpacks-and-magazines', 'Post-punk, industrial, synthpop, darkwave and coldwave with a darker danceable edge.', NULL),
    -- Permanent Phase | existing export description
    (1639370, 'wmbr', 'wmbr-permanent-phase', 'Music across disparate fan cultures, including K-pop, punk and metal.', NULL),
    -- Whatever Forever | existing export description
    (1639371, 'wmbr', 'wmbr-whatever-forever', 'A genre-hopping personal music selection spanning rock, metal, indie, alternative, pop, hip-hop and electronic.', NULL),
    -- The Lethal List | existing export description
    (1639372, 'wmbr', 'wmbr-the-lethal-list', 'Afro-influenced, R&B and electronic grooves with jazz, future funk and soul influences.', NULL),
    -- Compas sur FM | existing export description
    (1639373, 'wmbr', 'wmbr-compas-sur-fm', 'Haitian compas music.', NULL),
    -- Haiti Focus | existing export description
    (1639374, 'wmbr', 'wmbr-haiti-focus', 'Interviews, reports and community information for Haitian listeners on politics, immigration law, healthcare, education, women''s issues and life in Haiti and its diaspora, alongside some music.', NULL),
    -- Sound and Fury | https://wmbr.org/cgi-bin/show?id=9483
    (1639375, 'wmbr', 'wmbr-sound-and-fury', 'Dramatic and unconventional spoken-word radio presented by Dave Goodman.', NULL),
    -- Bass Case | https://wmbr.mit.edu/cgi-bin/show?eid=38593
    (1639376, 'wmbr', 'wmbr-bass-case', 'An eclectic music selection deliberately crossing genre boundaries.', NULL),
    -- Sparks & Embers | existing export description
    (1639377, 'wmbr', 'wmbr-sparks-embers', 'Music and discussion on infrastructure and urban planning, including cities, people, transportation and water systems.', NULL),
    -- Africa Kabisa | existing export description
    (1639378, 'wmbr', 'wmbr-africa-kabisa', 'Classic and contemporary African and Afro-Caribbean music, including soukous, rumba, zouk, kompa, makossa and mbalax.', NULL),
    -- Purl Jam | https://www.track-blaster.com/wmbr/playlist.php?id=62929
    (1639379, 'wmbr', 'wmbr-purl-jam', 'Music for knitting and other crafting, including upbeat pop and new wave favourites.', NULL),
    -- Porcelain Cow | existing export description
    (1639380, 'wmbr', 'wmbr-porcelain-cow', 'A personal mix of dream pop, Appalachian folk, contemporary R&B and other music.', NULL),
    -- House No House | https://wmbr.org/cgi-bin/show?id=9576
    (1639381, 'wmbr', 'wmbr-house-no-house', 'A reflective, melancholy-leaning personal music show that pointedly avoids house music.', NULL),
    -- Mayan Mix Masters | existing export description
    (1639382, 'wmbr', 'wmbr-mayan-mix-masters', 'Mayan music across genres and eras, alongside discussion of traditions, daily life, archaeology and linguistics, primarily in Kaqchikel and K’iche’ Maya.', NULL),
    -- For Your Pleasure | existing export description
    (1639383, 'wmbr', 'wmbr-for-your-pleasure', 'Romantic R&B, jazz and ballads with dedications, requests and uplifting words for a relaxed listening mood.', NULL),
    -- Stormy Weather | existing export description
    (1639384, 'wmbr', 'wmbr-stormy-weather', 'Expressive, sometimes obscure blues and soul.', NULL),
    -- Ceangal Ceilteach | https://wmbr.mit.edu/cgi-bin/show?id=9343
    (1639385, 'wmbr', 'wmbr-ceangal-ceilteach', 'Music from the Celtic diaspora spanning hip-hop, rap, jazz and other genres in Celtic languages.', NULL),
    -- Research & Development | existing export description
    (1639386, 'wmbr', 'wmbr-research-development', 'Forward-looking jazz from the 1940s to today, including artist features, classic tenor saxophone and jazz event information.', NULL),
    -- Not Brahms and Liszt | existing export description
    (1639387, 'wmbr', 'wmbr-not-brahms-and-liszt', 'Classical and contemporary concert music composed in the 20th and 21st centuries.', NULL),
    -- Box of Maniacs | https://www.wmbr.org/cgi-bin/show?id=9347
    (1639388, 'wmbr', 'wmbr-box-of-maniacs', 'Experimental and unsettling underground sounds with hints of melody, spanning unusual pre- and post-genre music.', NULL),
    -- The Willows | https://www.track-blaster.com/wmbr/playlist.php?id=61199 | https://wmbr.org/cgi-bin/show?eid=35277
    (1639389, 'wmbr', 'wmbr-the-willows', 'Experimental and atmospheric sound works, noise, unusual instrumental music and occasional spoken-word recordings.', 'https://mastodon.mit.edu/@willowswmbr'),
    -- Bats in the Belfry | existing export description
    (1639390, 'wmbr', 'wmbr-bats-in-the-belfry', 'Atmospheric gothic and ethereal music from medieval chant to gothic rock, deathrock, darkwave, neoclassical and dark ambient.', NULL),
    -- Magically Mundane | https://www.wmbr.org/cgi-bin/show?id=9452 | https://track-blaster.com/wmbr/playlist.php?id=62078
    (1639391, 'wmbr', 'wmbr-magically-mundane', 'Imaginative, atmospheric music including classical, minimalist, folk and soundtrack selections, with occasional readings.', NULL),
    -- Shadows of the Common | existing export description
    (1639392, 'wmbr', 'wmbr-shadows-of-the-common', 'An imaginative narrative programme telling strange, fantastical and fictional stories set in greater Boston.', NULL),
    -- If 6 Was 9 | existing export description
    (1639393, 'wmbr', 'wmbr-if-6-was-9', 'A soulful and varied morning music mix inspired by Hendrix, ranging from jazz to punk.', NULL),
    -- Lost Futures | existing export description
    (1639394, 'wmbr', 'wmbr-lost-futures', 'Retro-futuristic synthpop and new wave.', NULL),
    -- The New Edge | existing export description
    (1639395, 'wmbr', 'wmbr-the-new-edge', 'Innovative instrumental music across genres and time periods.', NULL),
    -- The Jazz Train | existing export description
    (1639396, 'wmbr', 'wmbr-the-jazz-train', 'Jazz and related musical traditions, often revisiting recordings made on a particular date in jazz history.', NULL),
    -- DJ Awesome and the Wonderfriends | https://www.track-blaster.com/wmbr/playlist.php?id=62866
    (1639397, 'wmbr', 'wmbr-dj-awesome-and-the-wonderfriends', 'A long-running, personally curated mix of alternative and indie music, including rock, electronic and post-punk, often arranged around themes.', 'http://djawesome.tumblr.com/'),
    -- Lunie Tunes | existing export description
    (1639398, 'wmbr', 'wmbr-lunie-tunes', 'An eclectic, atmospheric music mix including swirling shoegaze and rock.', NULL),
    -- Pipeline! | https://wmbr.mit.edu/cgi-bin/show?id=8001 | https://www.track-blaster.com/wmbr/playlist.php?id=62709
    (1639399, 'wmbr', 'wmbr-pipeline', 'A showcase for local Boston and New England artists, featuring new releases, local rock and live music.', 'https://pipeline.wmbr.org/'),
    -- Evacuate the Station! | existing export description
    (1639400, 'wmbr', 'wmbr-evacuate-the-station', 'A laid-back selection of indie music and bedroom pop.', NULL),
    -- What Just Happened | existing export description
    (1639401, 'wmbr', 'wmbr-what-just-happened', 'An unpredictable personal soundtrack spanning darkwave, indie, pop-rock and electronic music.', NULL),
    -- Jazz on a Summer\'s Afternoon | existing export description
    (1639402, 'wmbr', 'wmbr-jazz-on-a-summer-s-afternoon', 'Swinging jazz to start the morning.', NULL),
    -- The Big Beat | existing export description
    (1639403, 'wmbr', 'wmbr-the-big-beat', 'An eclectic, international mix of music and sounds ranging from the 1950s to new releases.', NULL),
    -- Space Is Deep | existing export description
    (1639404, 'wmbr', 'wmbr-space-is-deep', 'Space-themed psychedelic, electronic and ambient music.', NULL),
    -- In the Margin of the Other | existing export description
    (1639405, 'wmbr', 'wmbr-in-the-margin-of-the-other', 'An adventurous, thought-provoking mix of music, poetry and experimental sound.', NULL),
    -- Sublimation Station | existing export description
    (1639406, 'wmbr', 'wmbr-sublimation-station', 'Hypnotic, rhythmic music from around the world, including krautrock, Brazilian psychedelia and West African sounds.', NULL),
    -- The Transfer Station | existing export description
    (1639407, 'wmbr', 'wmbr-the-transfer-station', 'Eclectic music, readings and thoughts in an imaginative and reflective variety show.', NULL),
    -- Codependent | existing export description
    (1639408, 'wmbr', 'wmbr-codependent', 'Experimental hip-hop, electronic music, folk, hypnagogic pop and alternative rock alongside friendly between-track conversation.', NULL),
    -- A Trane | https://podfollow.com/the-a-trane-radio-program-cfro/view
    (1639409, 'cfro', 'cfro-a-trane', 'Jazz and adventurous improvised music from different eras and styles, highlighting new releases and the Vancouver music community.', NULL),
    -- Art of Beatz | existing export description
    (1639410, 'cfro', 'cfro-art-of-beatz', 'Electronic music of many styles and tempos, presented by Vancouver DJs Kuma and Motomasa.', NULL),
    -- Better Days | existing export description
    (1639411, 'cfro', 'cfro-better-days', 'Traditional and contemporary folk and roots music from local artists and musicians around the world.', NULL),
    -- Accordion Noir | existing export description
    (1639412, 'cfro', 'cfro-accordion-noir', 'A playful global exploration of the accordion across genres, from punk to tango, with interviews and occasional experimental sessions.', NULL),
    -- At The Movies | existing export description
    (1639840, 'cjlo', 'cjlo-at-the-movies', 'A movie talk show covering new theatrical and home releases, industry news, box office results and film history, with excerpts of memorable movie music and sounds.', NULL),
    -- AMMARA | existing export description
    (1639907, 'rinse', 'rinse-ammara', 'Trance, hard house and techno covering new artists and established scene favorites.', NULL),
    -- Amaliah | existing export description
    (1639909, 'rinse', 'rinse-amaliah', 'Amaliah''s Borne Fruits label showcases UK underground music, guest DJs and unreleased dance tracks.', NULL),
    -- Bok Bok | existing export description
    (1639942, 'rinse', 'rinse-bok-bok', 'An eclectic mix rooted in UK sound-system culture, covering grime, house and grassroots club music beyond those genres.', NULL),
    -- Chamber45 | existing export description
    (1639953, 'rinse', 'rinse-chamber45', 'A twist on grime and dance music from Chamber45.', NULL),
    -- Buckley | existing export description
    (1639965, 'rinse', 'rinse-buckley', 'Dark garage, dubstep and percussive bass music drawing on the UK underground sounds of the early 2000s.', NULL),
    -- Clementaum | https://www.rinse.fm/shows/pra-fritar-e-rebolar-by-clementaum
    (1639967, 'rinse', 'rinse-clementaum', 'Vigorous club sets with international and Brazilian guests, blending baile funk, Latin music, house and techno.', NULL),
    -- Dean Bryce | existing export description
    (1639983, 'rinse', 'rinse-dean-bryce', 'Forward-thinking house, techno, reggae and hip-hop selections balancing new releases with overlooked records from a deep personal collection.', NULL),
    -- Dance Regular | existing export description
    (1639988, 'rinse', 'rinse-dance-regular', 'EVM128''s label showcases emerging underground dance artists, UK jazz, broken beat and new UK garage.', NULL),
    -- Cormac | https://www.rinse.fm/episodes/cormac-30-11-2026-0900
    (1639994, 'rinse', 'rinse-cormac', 'A dance selection showcasing favorite records, overlooked anthems and house music discoveries.', NULL),
    -- CoOp Presents | existing export description
    (1639995, 'rinse', 'rinse-coop-presents', 'IG Culture and Alex Phountzi spotlight bruk and broken beat from London and beyond with guest selectors.', NULL),
    -- Continental GT | existing export description
    (1639996, 'rinse', 'rinse-continental-gt', 'Birmingham dancefloor selections centered on UK funky and house music.', NULL),
    -- DJ Love | https://www.rinse.fm/shows/dj-love/
    (1639999, 'rinse', 'rinse-dj-love', 'Groovy, euphoric techno sets with tribal rhythms and occasional house, garage and old-school sounds.', NULL),
    -- DREA | https://www.rinse.fm/shows/drea
    (1640013, 'rinse', 'rinse-drea', 'An uplifting global selection centered on house, often incorporating funk, soul, R&B and garage.', NULL),
    -- Donsurf | existing export description
    (1640016, 'rinse', 'rinse-donsurf', 'A dance selection exploring the many flavors of broken beat and bruk.', NULL),
    -- Eclecticist | https://www.rinse.fm/shows/eclecticist
    (1640029, 'rinse', 'rinse-eclecticist', 'An eclectic music mix connecting culture and identity through techno, soul, jungle and dubstep.', NULL),
    -- Dyslecta | existing export description
    (1640036, 'rinse', 'rinse-dyslecta', 'An exploration of techno''s boundaries and its musical connections with bass music.', NULL),
    -- Fever AM | existing export description
    (1640037, 'rinse', 'rinse-fever-am', 'Mor Elian and Rhyw showcase their label''s unusual dance tracks and futuristic experimental club sounds.', NULL),
    -- Esk | https://www.rinse.fm/shows/esk
    (1640044, 'rinse', 'rinse-esk', 'A new-music discovery show with conversation and selections spanning rap, R&B and jazz from the UK and around the world.', NULL),
    -- EMA | existing export description
    (1640048, 'rinse', 'rinse-ema', 'A dub-heavy low-frequency exploration with guests from Dublin and further afield, celebrating contemporary sound-system culture.', NULL),
    -- G33 | existing export description
    (1640055, 'rinse', 'rinse-g33', 'Varied programming that combines emerging music producers, world music, forceful guest mixes, features and interviews, with a focus on the communities behind them.', NULL),
    -- Freshta | existing export description
    (1640058, 'rinse', 'rinse-freshta', 'New bass, breaks and underground club music.', NULL),
    -- Fracture | https://www.rinse.fm/shows/fracture
    (1640064, 'rinse', 'rinse-fracture', 'A jungle-centered exploration of UK electronic dance music, incorporating bass, footwork, electro and occasional ambient sounds.', NULL),
    -- Flyo | existing export description
    (1640067, 'rinse', 'rinse-flyo', 'The latest underground and mainstream UK and US rap spanning drill, West Coast G-funk and other styles.', NULL),
    -- Ghoulish | https://www.rinse.fm/shows/ghoulish-2
    (1640081, 'rinse', 'rinse-ghoulish', 'Unreleased productions and mixed selections centered on house, garage and minimal electronic music.', NULL),
    -- I. JORDAN | existing export description
    (1640082, 'rinse', 'rinse-i-jordan', 'High-energy, uplifting house, garage and techno with forthcoming productions from I. JORDAN.', NULL),
    -- Hi-Fidelity | https://www.rinse.fm/shows/hi-fidelity
    (1640095, 'rinse', 'rinse-hi-fidelity', 'Rotating London listening-bar selectors play eclectic, often relaxed selections spanning jazz, soul, ambient, disco and electronic music.', NULL),
    -- Jacques Greene | https://www.rinse.fm/shows/jacques-greene
    (1640101, 'rinse', 'rinse-jacques-greene', 'Newer electronic sounds exploring the softer side of contemporary dance music, from house to techno and broken beats.', NULL),
    -- Interplanetary Criminal | existing export description
    (1640108, 'rinse', 'rinse-interplanetary-criminal', 'High-energy UK rave music from past and present: 2-step, four-on-the-floor and speed garage, breaks, jungle and hard house.', NULL),
    -- Jossy Mitsu | existing export description
    (1640113, 'rinse', 'rinse-jossy-mitsu', 'Fresh progressive club sounds from around the world, spanning techno, bass and 160 BPM styles, with informal, friendly hosting.', NULL),
    -- Jeremy Sylvester | existing export description
    (1640122, 'rinse', 'rinse-jeremy-sylvester', 'House and garage selections from veteran DJ and producer Jeremy Sylvester.', NULL),
    -- JD. REID | existing export description
    (1640125, 'rinse', 'rinse-jd-reid', 'Genre-bridging DJ mixes of hip-hop, trap, jazz, pop and the diverse sounds of London''s music scene.', NULL),
    -- Katy B | existing export description
    (1640134, 'rinse', 'rinse-katy-b', 'A vocal-driven exploration of relationships and rave culture, with sounds drawn from the UK underground.', NULL),
    -- Kush Jones | https://www.rinse.fm/shows/kush-jones
    (1640147, 'rinse', 'rinse-kush-jones', 'Futuristic bass-heavy mixes fusing the rhythms of footwork, techno and club music with hip-hop, dancehall and experimental sounds.', NULL),
    -- Kojay | existing export description
    (1640150, 'rinse', 'rinse-kojay', 'An energetic electronic dance mix exploring music rooted in the African diaspora, emphasizing groovy basslines, synths and strong vocals.', NULL),
    -- KILIMANJARO | existing export description
    (1640156, 'rinse', 'rinse-kilimanjaro', 'A party-oriented mix combining Afro dance music, amapiano, house and global sounds.', NULL),
    -- Lupe Fuentes | existing export description
    (1640161, 'rinse', 'rinse-lupe-fuentes', 'Dancefloor selections connecting Latin rhythms and tribal percussion.', NULL),
    -- Lu.Re | existing export description
    (1640163, 'rinse', 'rinse-lu-re', 'Garage-influenced grooves and chunky UK rave sounds.', NULL),
    -- LIZZ | existing export description
    (1640167, 'rinse', 'rinse-lizz', 'Contemporary reggaeton and neoperreo celebrating female empowerment and experimentation in Latin American club culture.', NULL),
    -- LILA | existing export description
    (1640170, 'rinse', 'rinse-lila', 'Percussive, soulful selections spanning jazz, broken beat and soul, with new releases and older discoveries.', NULL),
    -- Manuel Darquart | https://www.rinse.fm/shows/manuel-darquart
    (1640177, 'rinse', 'rinse-manuel-darquart', 'Adventures in Paradise combines older discoveries and new music with a warm, balmy house sensibility.', NULL),
    -- Manami | existing export description
    (1640180, 'rinse', 'rinse-manami', 'Dancefloor favorites across broken beat, 140 BPM bass styles, footwork and jungle.', NULL),
    -- Man Power | https://www.rinse.fm/shows/man-power
    (1640181, 'rinse', 'rinse-man-power', 'An anything-goes dance-music selection, often house-centered, featuring guest DJs and varied musical tastes.', NULL),
    -- malix | existing export description
    (1640183, 'rinse', 'rinse-malix', 'Bouncy, energetic mixes blending Latin house, Afro tech and house music.', NULL),
    -- Mr. Redley | existing export description
    (1640184, 'rinse', 'rinse-mr-redley', 'An exploration of Black electronic music from a North London selector.', NULL),
    -- Morf | https://www.rinse.fm/shows/in-amongst-it-with-morf
    (1640188, 'rinse', 'rinse-morf', 'An irreverent, researched interview show with hot takes, challenges and conversations spotlighting underground artists and their stories.', NULL),
    -- Nervous Horizon | existing export description
    (1640210, 'rinse', 'rinse-nervous-horizon', 'TSVI and Tommy Wallwork select contemporary club tracks from international dance scenes.', NULL),
    -- OSSX | https://www.rinse.fm/shows/ossx
    (1640217, 'rinse', 'rinse-ossx', 'A high-energy club collective moves between jungle, breakbeat, house, drum and bass and dubstep, featuring guest selections.', NULL),
    -- Oneman | existing export description
    (1640219, 'rinse', 'rinse-oneman', 'Pirate-radio-influenced DJ sessions featuring upfront UK garage, house, breaks and electro, with guest mixes from current favorite DJs and producers.', NULL),
    -- Oblig | existing export description
    (1640226, 'rinse', 'rinse-oblig', 'Club selections that bridge the boundaries between grime, techno and dubstep.', NULL),
    -- Ploy | existing export description
    (1640231, 'rinse', 'rinse-ploy', 'Dark, rolling peak-time club music with a distinctly UK dancefloor approach.', NULL),
    -- Plastician | existing export description
    (1640232, 'rinse', 'rinse-plastician', 'Upfront electronic music with a strong focus on bass.', NULL),
    -- Phonica Records | existing export description
    (1640235, 'rinse', 'rinse-phonica-records', 'Record shop staff select recent and standout house, techno, tech-house, minimal and experimental records.', NULL),
    -- Pariah | existing export description
    (1640238, 'rinse', 'rinse-pariah', 'Adventurous underground electronic selections bridging techno and house with more experimental sounds.', NULL),
    -- Paradise | existing export description
    (1640242, 'rinse', 'rinse-paradise', 'Jamie Jones and the Paradise crew bring house and techno through live dancefloor recordings, emerging-artist mixes and after-hours selections.', NULL),
    -- Papaoul | existing export description
    (1640244, 'rinse', 'rinse-papaoul', 'New music discoveries from international underground and alternative scenes.', NULL),
    -- Russ Ryan | existing export description
    (1640269, 'rinse', 'rinse-russ-ryan', 'Soulful selections ranging from gospel and rare groove to R&B and house.', NULL),
    -- Roska | existing export description
    (1640275, 'rinse', 'rinse-roska', 'DJ mixes bringing together UK funky, UK garage and tribal rhythms.', NULL),
    -- Silencer | existing export description
    (1640277, 'rinse', 'rinse-silencer', 'Grime and related 140 BPM bass music from veteran producer and DJ Silencer.', NULL),
    -- Shuffle \'n\' Swing | existing export description
    (1640278, 'rinse', 'rinse-shuffle-n-swing', 'An exploration of underground UK garage from its earlier sounds to new releases.', NULL),
    -- Sharnie | existing export description
    (1640281, 'rinse', 'rinse-sharnie', 'Inventive bass-heavy club music that moves freely between techno, breaks and related sounds.', NULL),
    -- Serenda | https://www.rinse.fm/shows/serenda
    (1640285, 'rinse', 'rinse-serenda', 'Raw, hypnotic and soulful DJ sets exploring deep house, percussive techno and breaks with a punk sensibility.', NULL),
    -- Scratchclart | existing export description
    (1640289, 'rinse', 'rinse-scratchclart', 'A club mix rooted in South African gqom and amapiano and their UK counterparts, with excursions into UK funky and grime.', NULL),
    -- Steel City Dance Discs | https://www.rinse.fm/shows/steel-city-dance-discs
    (1640293, 'rinse', 'rinse-steel-city-dance-discs', 'The Australian label''s dancefloor selections and guest mixes traverse techno, jungle, bass, garage, house and breakbeat.', NULL),
    -- Taylah Elaine | existing export description
    (1640306, 'rinse', 'rinse-taylah-elaine', 'Global club music connecting a worldwide community through grime, bass, UK funky, hip-hop and related influences.', NULL),
    -- Tasha | existing export description
    (1640307, 'rinse', 'rinse-tasha', 'Driving techno grooves influenced by UK bass culture and Berlin and Detroit four-on-the-floor sounds, mixing fresh tracks and older gems.', NULL),
    -- Surusinghe | https://www.rinse.fm/shows/surusinghe
    (1640317, 'rinse', 'rinse-surusinghe', 'Lighthearted, lively guest mixes and favorite recent club music ranging from bass and jungle to reggaeton, house and broken beats.', NULL),
    -- Tom Ravenscroft | https://www.rinse.fm/shows/tom-ravenscroft
    (1640325, 'rinse', 'rinse-tom-ravenscroft', 'A broad musical discovery show highlighting experimental and electronic sounds, ambient music, dub, new finds and cherished records.', NULL),
    -- The North Quarter | existing export description
    (1640332, 'rinse', 'rinse-the-north-quarter', 'The Amsterdam label showcases soulful drum and bass.', NULL),
    -- The MoodSwing Show | existing export description
    (1640333, 'rinse', 'rinse-the-moodswing-show', 'Perception and Lady Passion select underground house and garage.', NULL),
    -- Utopia Presents | existing export description
    (1640343, 'rinse', 'rinse-utopia-presents', 'The Utopia crew and guests share soulful dance music including deep house, Afro-electronic sounds, broken beat, disco and rare groove.', NULL),
    -- Uncle Dugs | https://www.rinse.fm/shows/uncle-dugs-2
    (1640346, 'rinse', 'rinse-uncle-dugs', 'Old-school rave, jungle and drum and bass selections paired with stories and history from the UK pirate radio scene.', NULL),
    -- Yung Singh | https://www.rinse.fm/shows/yung-singh
    (1640351, 'rinse', 'rinse-yung-singh', 'A genre-crossing show highlighting admired artists and music beyond Yung Singh''s usual club repertoire, including garage, jungle, grime and broken beat.', NULL),
    -- Yazmin Lacey | https://www.rinse.fm/shows/yazmin-lacey
    (1640353, 'rinse', 'rinse-yazmin-lacey', 'An upbeat morning show with soul, R&B and other music, friendly conversations and guest selectors.', NULL),
    -- Y U QT | https://www.rinse.fm/shows/y-u-qt
    (1640357, 'rinse', 'rinse-y-u-qt', 'Garage-led dancefloor favorites, house, trance and breakbeat reflecting the music in the duo''s sets and listening lives.', NULL),
    -- Wisdom Teeth | https://www.rinse.fm/shows/wisdom-teeth
    (1640362, 'rinse', 'rinse-wisdom-teeth', 'Facta and K-Lone share exploratory selections from their label and guests, ranging from ambient and downtempo to dubstep, house and techno.', NULL),
    -- Storm Mollison | existing export description
    (1640371, 'rinse', 'rinse-storm-mollison', 'Steamy club grooves spanning house, garage and 2-step.', NULL),
    -- Stones Taro | existing export description
    (1640372, 'rinse', 'rinse-stones-taro', 'A Kyoto-based selector explores bass music, house and jungle, including upcoming productions and Japanese artists.', NULL),
    -- SK Vibemaker | existing export description
    (1640374, 'rinse', 'rinse-sk-vibemaker', 'Discover new music through artist spotlights, detailed interviews and DJ mixes.', NULL),
    -- Papa Nugs | existing export description
    (1640384, 'rinse', 'rinse-papa-nugs', 'House music from the early 1990s to the present, combined with trance, breakbeat and new unreleased productions.', NULL),
    -- Main Phase | existing export description
    (1640398, 'rinse', 'rinse-main-phase', 'Classic and contemporary UK garage, dubstep and jungle.', NULL),
    -- Jasper James | existing export description
    (1640412, 'rinse', 'rinse-jasper-james', 'A selection of house and techno discoveries from Jasper James.', NULL),
    -- Heras Records | https://www.rinse.fm/shows/sports-banger-presents-heras
    (1640419, 'rinse', 'rinse-heras-records', 'Klose One and Jonny Banger present label artists through interviews and guest mixes spanning techno, house, electro and bass.', NULL),
    -- Harri Pepper | https://www.rinse.fm/shows/harri-pepper
    (1640421, 'rinse', 'rinse-harri-pepper', 'Spacey, unhurried electronic music favoring chugging grooves, house, minimal, ambient and experimental sounds.', NULL),
    -- George FitzGerald | https://www.rinse.fm/shows/george-fitzgerald
    (1640424, 'rinse', 'rinse-george-fitzgerald', 'New music exploring the deeper side of electronic and club sounds, especially house and techno.', NULL),
    -- Ella Knight | existing export description
    (1640430, 'rinse', 'rinse-ella-knight', 'Tasteful selections of soulful house, classic disco and pumping 1990s house and garage.', NULL),
    -- Eliza Rose | https://www.rinse.fm/shows/eliza-rose
    (1640432, 'rinse', 'rinse-eliza-rose', 'Vinyl-centered selections from Rosebud Recordings, featuring groove-led soul, house, garage, funk and disco.', NULL),
    -- DJ Plead | existing export description
    (1640440, 'rinse', 'rinse-dj-plead', 'Rhythm-forward electronic selections combining percussion, ambient textures and Arabic musical influences.', NULL),
    -- Diffrent | existing export description
    (1640441, 'rinse', 'rinse-diffrent', 'High-energy new UK garage, speed garage, bass and hardgroove, connecting German and British club culture.', NULL),
    -- Charles Green | https://www.rinse.fm/shows/charles-green
    (1640451, 'rinse', 'rinse-charles-green', 'Vinyl selections drawn from a diverse collection, spanning house, garage, techno, electro and broken beats.', NULL),
    -- Brighter Days Family | https://www.rinse.fm/shows/brighter-days
    (1640455, 'rinse', 'rinse-brighter-days-family', 'A sunny group showcase of reggae, jungle and broken beat, featuring selectors from the Brighter Days community.', NULL),
    -- Ben Hauke | existing export description
    (1640458, 'rinse', 'rinse-ben-hauke', 'A relaxed mix of house, techno and broken beat, balancing new music with overlooked older records.', NULL),
    -- 7ip7o3 | https://www.rinse.fm/shows/7ip7o3
    (1640467, 'rinse', 'rinse-7ip7o3', 'A fun, genre-crossing dance mix emphasizing breakbeat, electro and bass.', NULL),
    -- 1985 Music | existing export description
    (1640468, 'rinse', 'rinse-1985-music', 'Alix Perez''s label presents forward-looking electronic music rooted in 170 and 85 BPM styles, with room for related sounds.', NULL),
    -- Jazz from Jax Brewery | existing export description
    (1640469, 'wwoz', 'wwoz-jazz-from-jax-brewery', 'An afternoon selection of jazz on WWOZ.', NULL),
    -- New Orleans Music Show | existing export description
    (1640470, 'wwoz', 'wwoz-new-orleans-music-show', 'A midday music program highlighting the musicians and musical traditions of New Orleans.', NULL),
    -- The Morning Set | existing export description
    (1640471, 'wwoz', 'wwoz-the-morning-set', 'A morning program featuring contemporary jazz.', NULL),
    -- Traditional Jazz | existing export description
    (1640472, 'wwoz', 'wwoz-traditional-jazz', 'A selection of traditional jazz.', NULL),
    -- Dave’s Scream of Consciousness | existing export description
    (1641583, 'cfro', 'cfro-daves-scream-of-consciousness', 'Live and recorded music with interviews and stories from local and touring musicians and the wider arts community.', NULL),
    -- De Facto Radio | existing export description
    (1641584, 'cfro', 'cfro-de-facto-radio', 'Investigative journalism examining systems of power, institutional accountability, civil rights and subjects including policing, prisons, housing and drug laws.', NULL),
    -- People First Radio | existing export description
    (1641586, 'cfro', 'cfro-people-first-radio', 'Informative health and wellness discussions focusing on mental health, housing insecurity, addiction, recovery and harm reduction.', NULL),
    -- Acceleration Radio | existing export description
    (1641588, 'cfro', 'cfro-acceleration-radio', 'An experimental audio-visual music project from Vancouver, presenting adventurous sound programming.', NULL),
    -- Arts Rational | existing export description
    (1641589, 'cfro', 'cfro-arts-rational', 'Interviews and arts commentary exploring local theatre, film, serious music, dance, visual art and festivals.', NULL),
    -- Gender Queeries | existing export description
    (1641590, 'cfro', 'cfro-gender-queeries', 'A community-oriented discussion of queer, trans and feminist issues, with attention to local talent, events and creative work.', NULL),
    -- Out and About in Canada | existing export description
    (1641591, 'cfro', 'cfro-out-and-about-in-canada', 'A queer community variety programme highlighting Two-Spirit and LGBTQ+ organizations, artists, performers, writers, music, families and world news.', NULL),
    -- Why a Duck? | existing export description
    (1641592, 'cfro', 'cfro-why-a-duck', 'Jazz and classic recordings presented with an irreverent, playful approach.', NULL),
    -- World Poetry Café | existing export description
    (1641593, 'cfro', 'cfro-world-poetry-cafe', 'A global poetry programme celebrating literary expression, community connection and intercultural understanding, with special segments for youth and remembrance.', NULL),
    -- Pylon Radio | existing export description
    (1641594, 'cfro', 'cfro-pylon-radio', 'A freeform music programme centred on psychedelic rock, punk and folk music.', NULL),
    -- In the Pines | existing export description
    (1641595, 'cfro', 'cfro-in-the-pines', 'Traditional and newer bluegrass, old-time music and country, spanning honky-tonk, western swing and alternative country, along with information about live music events.', NULL),
    -- Basement Brew Crew | existing export description
    (1641596, 'cfro', 'cfro-basement-brew-crew', 'Four Vancouver comedians share a humorous look at the week''s events, local arts and culture through music, original sketches and spontaneous conversation.', NULL),
    -- The Weekly Recap | existing export description
    (1641597, 'cfro', 'cfro-the-weekly-recap', 'A weekly local newscast covering recent stories and developments throughout Greater Vancouver.', NULL),
    -- Vancouver Dance Radio | existing export description
    (1641598, 'cfro', 'cfro-vancouver-dance-radio', 'A high-energy dance music show featuring trance, hardstyle and other fast-paced rave sounds from around the world, with support for local producers and DJs.', NULL),
    -- Soundscape | existing export description
    (1641600, 'cfro', 'cfro-soundscape', 'Experimental audio culture explored through field recordings, soundscapes, unusual music, interviews, artist profiles, essays and spoken-word pieces.', NULL),
    -- Discussion | existing export description
    (1641601, 'cfro', 'cfro-discussion', 'An interactive current affairs discussion with guests and listeners examining major issues from local concerns to international developments.', NULL),
    -- Conscious Living | existing export description
    (1641602, 'cfro', 'cfro-conscious-living', 'Conversations about alternative approaches to psychology, health, education, science, community and philosophy, with an emphasis on personal and social transformation.', NULL),
    -- Métis Matters | existing export description
    (1641603, 'cfro', 'cfro-metis-matters', 'Métis perspectives on identity, ancestry and culture, shared through personal discussion, stories and songs.', NULL),
    -- Radio Bandcouver | existing export description
    (1641604, 'cfro', 'cfro-radio-bandcouver', 'A wide-ranging music programme championing Vancouver''s local music scene alongside other independent artists, with a close connection to live performances.', NULL),
    -- No Apologies Necessary | existing export description
    (1641605, 'cfro', 'cfro-no-apologies-necessary', 'Interviews with emerging Canadian musicians and other talent, interspersed with the artists'' own music.', NULL),
    -- Wax Poetic | existing export description
    (1641606, 'cfro', 'cfro-wax-poetic', 'Conversations and performances featuring poet laureates, spoken-word artists, poetry slammers and writers with new work.', NULL),
    -- Access Radio | existing export description
    (1641607, 'cfro', 'cfro-access-radio', 'Conversations about the experiences and issues of people living with disabilities.', NULL),
    -- Riverside Drive | existing export description
    (1641608, 'cfro', 'cfro-riverside-drive', 'A country music programme exploring the genre through Doug Lang''s personal selections.', NULL),
    -- West Coast Classics | existing export description
    (1641609, 'cfro', 'cfro-west-coast-classics', 'An expansive classical and composed-music programme spanning antiquity to the present, offering comparisons of recordings, rare works and cultural or historical context.', NULL),
    -- Urban Renewal Project | existing export description
    (1641610, 'cfro', 'cfro-urban-renewal-project', 'Underground hip-hop beyond the mainstream, including new tracks, classics, exclusives and obscure recordings.', NULL),
    -- Unsigned BC | existing export description
    (1641611, 'cfro', 'cfro-unsigned-bc', 'A showcase for music produced in British Columbia across genres, combining song reviews and music-based conversations about social issues with expert guests.', NULL),
    -- Each For All | existing export description
    (1641612, 'cfro', 'cfro-each-for-all', 'Interviews, profiles and reports exploring co-operatives, community enterprises and the wider social economy.', NULL),
    -- Prog Rock Alley | existing export description
    (1641613, 'cfro', 'cfro-prog-rock-alley', 'A survey of progressive rock since the 1960s, covering art rock, prog metal, experimental music and extended compositions.', NULL),
    -- African Vibes | existing export description
    (1641614, 'cfro', 'cfro-african-vibes', 'Africa and its diaspora explored through music, culture, history, news, interviews and events relevant to communities in British Columbia and beyond.', NULL),
    -- Crossroads | existing export description
    (1641615, 'cfro', 'cfro-crossroads', 'Vintage blues tracing musical traditions from the Mississippi Delta to Chicago and elsewhere.', NULL),
    -- Rock Talk‏‏‎ ‎‏‏‎ ‎ | existing export description
    (1641617, 'cfro', 'cfro-rock-talk', 'A rock-and-roll history show exploring the many genres that shaped rock, with a focus on neglected records and songs that never became hits.', NULL),
    -- What the Folk | existing export description
    (1641619, 'cfro', 'cfro-what-the-folk', 'Folk music in its broadest sense, with rotating hosts and selections from varied traditions around the world.', NULL),
    -- One O’Clock Jump | existing export description
    (1641620, 'cfro', 'cfro-one-oclock-jump', 'A lively blend of jazz and blues with occasional worldbeat, featuring different musical perspectives from rotating hosts.', NULL),
    -- All Over the Map | existing export description
    (1641621, 'cfro', 'cfro-all-over-the-map', 'Worldwide music with an emphasis on Asian traditions and rarely heard sounds, selected by a collective of hosts.', NULL),
    -- The Conversation Lab with Don Shafer | existing export description
    (1641622, 'cfro', 'cfro-the-conversation-lab-with-don-shafer', 'Conversations with community groups, nonprofits and changemakers about social justice, climate, race, gender, politics and the art of communicating across differences.', NULL),
    -- MIKS | existing export description
    (1641623, 'cfro', 'cfro-miks', 'A Polish-language programme mixing music with news, culture, current affairs and sports.', NULL),
    -- Reggae Xtended mix | existing export description
    (1641624, 'cfro', 'cfro-reggae-xtended-mix', 'An extended reggae music mix hosted by Louie Sutherland.', NULL),
    -- Caribbean Sounds | existing export description
    (1641625, 'cfro', 'cfro-caribbean-sounds', 'A Caribbean music mix including soca, reggae, Afro-American music and gospel.', NULL),
    -- The Reggae Show | existing export description
    (1641626, 'cfro', 'cfro-the-reggae-show', 'A long-running reggae show featuring music, commentary, news and cultural reflections.', NULL),
    -- Meleket Ethiopian Radio | existing export description
    (1641627, 'cfro', 'cfro-meleket-ethiopian-radio', 'Amharic-language programming combining current affairs and music relevant to the Ethiopian community.', NULL),
    -- America Latina Al Dia | existing export description
    (1641628, 'cfro', 'cfro-america-latina-al-dia', 'A bilingual programme now focused on Latin American music, selected to explore the region''s political, cultural and social justice themes through traditional and contemporary sounds.', NULL),
    -- Redeye | existing export description
    (1641629, 'cfro', 'cfro-redeye', 'Independent public affairs and arts coverage with a progressive perspective on current events, produced by a Vancouver media collective.', NULL),
    -- Roots Reggae | existing export description
    (1641631, 'cfro', 'cfro-roots-reggae', 'Reggae classics from the 1960s and 1970s combined with more recent releases.', NULL),
    -- Armenian Variety Show | existing export description
    (1641632, 'cfro', 'cfro-armenian-variety-show', 'An Armenian- and English-language variety programme featuring Armenian music, history, culture, news and local community events.', NULL),
    -- ReThreading Madness | existing export description
    (1641633, 'cfro', 'cfro-rethreading-madness', 'Trauma-informed mental health conversations with survivors, advocates, artists and researchers, exploring lived experience, healing, identity and justice.', NULL),
    -- The Wild Years | existing export description
    (1641634, 'cfro', 'cfro-the-wild-years', 'A contemporary survey of jazz through new releases and reissues, along with information on upcoming concerts.', NULL),
    -- The Nosh | existing export description
    (1641635, 'cfro', 'cfro-the-nosh', 'Conversations about the people, places and social issues behind food and drink.', NULL),
    -- Level the Vibes | existing export description
    (1641636, 'cfro', 'cfro-level-the-vibes', 'A vintage Jamaican music show featuring classic ska, rockers, reggae and roots recordings.', NULL),
    -- The Self Advocate | existing export description
    (1641637, 'cfro', 'cfro-the-self-advocate', 'A disability-focused arts and culture programme, covering music, performance, visual art, writing, podcasts and community events.', NULL),
    -- Blues in the Dark | existing export description
    (1641638, 'cfro', 'cfro-blues-in-the-dark', 'An exploration of postwar blues, R&B, soul, zydeco and gospel, mixing well-known and obscure recordings both old and new.', NULL),
    -- Think NDN | existing export description
    (1641639, 'cfro', 'cfro-think-ndn', 'An Indigenous community programme sharing stories and news, with First Nations artists, leaders, activists, Elders and traditional performers.', NULL),
    -- Stark Raven | existing export description
    (1641640, 'cfro', 'cfro-stark-raven', 'Conversations about prisons, incarceration and criminalization, centred on lived experience and alternatives to punitive institutions.', NULL),
    -- Oldies Theme | existing export description
    (1641641, 'cfro', 'cfro-oldies-theme', 'A themed rock-and-roll oldies show, connecting classic recordings through topics, seasons and tributes to departed musicians.', NULL),
    -- Backbeat | existing export description
    (1641643, 'cfro', 'cfro-backbeat', 'A lively journey through vintage popular music, highlighting overlooked artists and rediscovering lesser-known recordings.', NULL),
    -- Central City Foundation’s Hope Dialogue Series | existing export description
    (1641644, 'cfro', 'cfro-central-city-foundations-hope-dialogue-series', 'Community-centred discussions about Vancouver''s Downtown Eastside, giving people who live and work there a platform to address important local issues.', NULL),
    -- Words and Culture | https://www.wordsandculture.ca/
    (1641645, 'cfro', 'cfro-words-and-culture', 'Conversations with Indigenous knowledge and language keepers alongside music by Indigenous artists, created entirely by Indigenous producers, hosts and contributors.', 'https://www.wordsandculture.ca/'),
    -- The Rational | existing export description
    (1641647, 'cfro', 'cfro-the-rational', 'Alternative perspectives on local, national and international events, with interviews and discussions involving academics, activists, artists and political voices.', NULL),
    -- Bulland Awaaz | existing export description
    (1641648, 'cfro', 'cfro-bulland-awaaz', 'Music and community discussions exploring issues affecting South Asian communities.', NULL),
    -- Main and Hastings | existing export description
    (1641649, 'cfro', 'cfro-main-and-hastings', 'An outspoken Downtown Eastside programme combining political satire, street poetry and local politics.', NULL),
    -- Blackfeather | existing export description
    (1641650, 'cfro', 'cfro-blackfeather', 'Personal conversations with guests from different walks of life, sharing lived experiences, knowledge, hopes, concerns and community wisdom.', NULL),
    -- Eastside Stories | existing export description
    (1641651, 'cfro', 'cfro-eastside-stories', 'Music and community stories from Vancouver.', NULL),
    -- Talking Aging | existing export description
    (1641652, 'cfro', 'cfro-talking-aging', 'Public affairs conversations about aging and the issues facing older adults, challenging ageism and featuring expert perspectives.', NULL),
    -- Ecos de mi Pueblo | existing export description
    (1641653, 'cfro', 'cfro-ecos-de-mi-pueblo', 'A Spanish-language programme offering Indigenous perspectives on radio journalism, community stories and Latin American and global news, with Latin rock, ska and reggae selections.', NULL),
    -- Radio Six | existing export description
    (1641654, 'cfro', 'cfro-radio-six', 'A comforting Korean community show for Vancouver listeners, blending music and conversations about movies, travel and immigrant experiences.', NULL),
    -- Village Feedback | existing export description
    (1641655, 'cfro', 'cfro-village-feedback', 'A mindful blend of music and discussion, encouraging listener feedback and inclusive community participation.', NULL),
    -- Sundown Sound Radio FM | existing export description
    (1641656, 'cfro', 'cfro-sundown-sound-radio-fm', 'An interactive dance music programme featuring psytrance, hard dance, hardstyle, bounce and electro, along with commentary, local talent and related scene news.', NULL),
    -- Proetiq | https://proetiq.com/about/
    (1641657, 'cfro', 'cfro-proetiq', 'A platform for independent and underground R&B, hip-hop and indie music, interviewing emerging artists and highlighting local businesses and culture.', 'https://proetiq.com/'),
    -- Canadaland | https://www.canadaland.com/
    (1641658, 'cfro', 'cfro-canadaland', 'Independent Canadian news, political analysis, investigations and media criticism from an audience-funded journalism podcast.', 'https://www.canadaland.com/'),
    -- Let’s talk Canada | existing export description
    (1641659, 'cfro', 'cfro-lets-talk-canada', 'A curated selection of public affairs programmes focused on Canada.', NULL),
    -- Trois Beaux Canards | existing export description
    (1641771, 'ckdu', 'ckdu-trois-beaux-canards', 'A selection of French-language music hosted by Larry Steele.', NULL),
    -- The Bicipital Groove | existing export description
    (1641772, 'ckdu', 'ckdu-the-bicipital-groove', 'Ambient, new age and experimental music combined with conversations about embodiment, pain science and the human body in a playful, reflective hour.', NULL),
    -- Drag The Waters | existing export description
    (1641773, 'ckdu', 'ckdu-drag-the-waters', 'Rock, grunge, metal and alternative music, featuring local and lesser-known bands alongside overlooked B-sides and deep cuts from established artists.', NULL),
    -- Not Saved | existing export description
    (1641774, 'ckdu', 'ckdu-not-saved', 'A dark, eerie journey through metal, noise rock, grindcore and unsettling synthesizer music, embracing abrasive and atmospheric sounds.', NULL),
    -- Polyjamorous | existing export description
    (1641775, 'ckdu', 'ckdu-polyjamorous', 'A playful, theme-based exploration of music across genres, moving freely from opera and rap to bluegrass and punk.', NULL),
    -- Flow Chart | existing export description
    (1641776, 'ckdu', 'ckdu-flow-chart', 'A nostalgic exploration of niche musical genres, their originating subcultures, key artists and historical context.', NULL),
    -- Archival Revival | existing export description
    (1641777, 'ckdu', 'ckdu-archival-revival', 'A journey through CKDU''s vinyl library in alphabetical order, discovering records alongside new releases, recent acquisitions and guest selections.', NULL),
    -- Groove Maneuvers Radio | existing export description
    (1641778, 'ckdu', 'ckdu-groove-maneuvers-radio', 'Old-school funk, boogie, R&B and disco mixed with a raw, energetic dance-floor sensibility.', NULL),
    -- Big City Beats | existing export description
    (1641779, 'ckdu', 'ckdu-big-city-beats', 'Club-style live DJ mixes featuring house, electro, trap and trance.', NULL),
    -- Elegant Voltage | https://www.ckdu.ca/listen/hosts
    (1641780, 'ckdu', 'ckdu-elegant-voltage', 'A lively selection of overlooked music, digging into neglected older records while keeping an ear open for emerging artists.', NULL),
    -- Sleepless Nights | existing export description
    (1641781, 'kgnu', 'kgnu-sleepless-nights', 'A freeform late-night music and sound programme combining eclectic selections with more intense and extreme sonic explorations.', NULL),
    -- Under The Floorboards | existing export description
    (1641782, 'kgnu', 'kgnu-under-the-floorboards', 'DIY music alongside experimental audio art.', NULL),
    -- Electronic Air | existing export description
    (1641783, 'kgnu', 'kgnu-electronic-air', 'Electronic music exploration spanning intelligent dance music, ambient, house and related styles.', NULL),
    -- Corriente! | existing export description
    (1641784, 'kgnu', 'kgnu-corriente', 'A showcase of Latin American music ranging from traditional to contemporary sounds.', NULL),
    -- African Roots | existing export description
    (1641785, 'kgnu', 'kgnu-african-roots', 'A varied mix of traditional and contemporary African and Afro-Caribbean music, including Afrobeat, jit, rai, soukous and African jazz.', NULL),
    -- Reggae Bloodlines | existing export description
    (1641786, 'kgnu', 'kgnu-reggae-bloodlines', 'A reggae programme exploring its roots and related styles, including ska, rocksteady, dub and dancehall.', NULL),
    -- TerraSonic | existing export description
    (1641787, 'kgnu', 'kgnu-terrasonic', 'A freeform global music exploration, spanning Asian dub, Afrobeat, Indian breaks, Moroccan music and both established and emerging traditions.', NULL),
    -- Old Grass GNU Grass | existing export description
    (1641788, 'kgnu', 'kgnu-old-grass-gnu-grass', 'A bluegrass programme featuring traditional and contemporary recordings.', NULL),
    -- Honky Tonk Heroes | existing export description
    (1641789, 'kgnu', 'kgnu-honky-tonk-heroes', 'Country music spanning the genre''s history, classic recordings and newer artists.', NULL),
    -- Smash It Back! | existing export description
    (1641790, 'kgnu', 'kgnu-smash-it-back', 'A Colorado punk programme rooted in the legacy of KGNU''s Smash It Up radio show.', NULL),
    -- Dusty Grooves | existing export description
    (1641791, 'kgnu', 'kgnu-dusty-grooves', 'Classic funk and soul of the 1960s and 1970s alongside contemporary recordings inspired by the same traditions.', NULL),
    -- Blues Legacy | existing export description
    (1641792, 'kgnu', 'kgnu-blues-legacy', 'A blues music selection spanning vintage and contemporary recordings.', NULL),
    -- Metro Arts | existing export description
    (1641793, 'kgnu', 'kgnu-metro-arts', 'A community arts magazine with coverage of local creative events and developments.', NULL),
    -- Connections | existing export description
    (1641794, 'kgnu', 'kgnu-connections', 'A rotating-host call-in talk programme covering different topics and perspectives each week.', NULL),
    -- Jazz Lives | existing export description
    (1641795, 'kgnu', 'kgnu-jazz-lives', 'A jazz programme tracing the genre''s early recordings and musical influences.', NULL),
    -- Highway 322 | existing export description
    (1641796, 'kgnu', 'kgnu-highway-322', 'A dedicated selection of folk music and Americana.', NULL),
    -- It’s The Economy | existing export description
    (1641797, 'kgnu', 'kgnu-its-the-economy', 'Discussions with experts on economic issues affecting Colorado and beyond, with occasional investigations into technology and society.', NULL),
    -- Reggae Transfusion | existing export description
    (1641798, 'kgnu', 'kgnu-reggae-transfusion', 'A reggae mix showcasing a range of styles including dub and ska, presented by emerging KGNU DJs.', NULL),
    -- Musica Mundi | existing export description
    (1641799, 'kgnu', 'kgnu-musica-mundi', 'A worldwide music exploration ranging from obscure field recordings to contemporary interpretations of traditional styles.', NULL),
    -- Seolta Gael | existing export description
    (1641800, 'kgnu', 'kgnu-seolta-gael', 'Celtic music alongside exploration of Colorado''s Celtic community and culture.', NULL),
    -- The Heavy Set | existing export description
    (1641801, 'kgnu', 'kgnu-the-heavy-set', 'Adventurous jazz past and present, including free jazz, avant-garde recordings and new releases.', NULL),
    -- Sound Lab | https://kgnu.org/shows/sound-lab/null/; https://kgnu.org/music-posts/dj-feature-alex-lauria/
    (1641802, 'kgnu', 'kgnu-sound-lab', 'An exploratory evening freeform music programme, with an open-ended mix of styles.', NULL),
    -- Kabaret | existing export description
    (1641803, 'kgnu', 'kgnu-kabaret', 'Live studio sessions by local and national bands.', NULL),
    -- Hemispheres | existing export description
    (1641804, 'kgnu', 'kgnu-hemispheres', 'Interviews, panel discussions and occasional listener call-ins focused on national and international issues.', NULL),
    -- How On Earth | https://howonearthradio.org/
    (1641805, 'kgnu', 'kgnu-how-on-earth', 'A science news magazine featuring interviews with scientists, reported stories and science headlines from Colorado and worldwide.', 'https://howonearthradio.org/'),
    -- Present Edge | existing export description
    (1641806, 'kgnu', 'kgnu-present-edge', 'Contemporary classical, avant-garde and experimental music on the leading edge of composition.', NULL),
    -- A Classic Monday | existing export description
    (1641807, 'kgnu', 'kgnu-a-classic-monday', 'A broad exploration of classical music from historical periods such as the Baroque through unusual works and the avant-garde.', NULL),
    -- The Opera Box | existing export description
    (1641808, 'kgnu', 'kgnu-the-opera-box', 'Historic and contemporary opera recordings, with connections to the Colorado opera community.', NULL),
    -- Outsources | existing export description
    (1641809, 'kgnu', 'kgnu-outsources', 'News and information for and about the local LGBTQ+ community.', NULL),
    -- Labor Exchange | existing export description
    (1641810, 'kgnu', 'kgnu-labor-exchange', 'Interviews with workers and local and national labour activists about labour issues.', NULL),
    -- La Lucha Sigue | existing export description
    (1641811, 'kgnu', 'kgnu-la-lucha-sigue', 'A discussion programme covering Latin American and Caribbean stories and issues often overlooked by US media.', NULL),
    -- The Daily | https://www.nytimes.com/column/the-daily
    (1641812, 'kgnu', 'kgnu-the-daily', 'A concise daily news podcast from the New York Times, offering journalistic coverage and explanation of current events.', 'https://www.nytimes.com/column/the-daily'),
    -- Metro | existing export description
    (1641813, 'kgnu', 'kgnu-metro', 'Community-focused talk programming on issues affecting Denver, Boulder and Colorado''s Front Range.', NULL),
    -- Afternoon Sound Alternative | existing export description
    (1641814, 'kgnu', 'kgnu-afternoon-sound-alternative', 'An eclectic, freeform afternoon music mix.', NULL),
    -- Morning Sound Alternative | existing export description
    (1641815, 'kgnu', 'kgnu-morning-sound-alternative', 'An eclectic, freeform morning music mix.', NULL),
    -- A Public Affair | existing export description
    (1641816, 'kgnu', 'kgnu-a-public-affair', 'In-depth local news discussions and rotating special-interest talk series.', NULL),
    -- Morning Magazine | existing export description
    (1641817, 'kgnu', 'kgnu-morning-magazine', 'A local and regional news magazine covering public affairs, headlines and commentary.', NULL),
    -- Dub Palace | existing export description
    (1641818, 'kgnu', 'kgnu-dub-palace', 'An exploration of dub reggae.', NULL),
    -- Eclipse | existing export description
    (1641819, 'kgnu', 'kgnu-eclipse', 'A hip-hop mix connecting old-school sounds with contemporary styles and turntable scratching.', NULL),
    -- Lanterns Over the Rockies | existing export description
    (1641820, 'kgnu', 'kgnu-lanterns-over-the-rockies', 'A talk programme sharing stories and experiences from Colorado''s diverse Asian American communities.', NULL),
    -- Pasa La Voz | existing export description
    (1641821, 'kgnu', 'kgnu-pasa-la-voz', 'A Spanish-language information programme discussing issues such as health and education, encouraging community participation in the US.', NULL),
    -- Indian Voices | existing export description
    (1641822, 'kgnu', 'kgnu-indian-voices', 'Native American music, interviews, community announcements and discussions of Indigenous issues and culture.', NULL),
    -- Living Dialogues | existing export description
    (1641823, 'kgnu', 'kgnu-living-dialogues', 'Interviews exploring new approaches to personal development and societal and environmental transformation across fields.', NULL),
    -- Roots & Branches | existing export description
    (1641824, 'kgnu', 'kgnu-roots-branches', 'American folk music traditions and their contemporary variations.', NULL),
    -- Gospel Chime Hour | existing export description
    (1641825, 'kgnu', 'kgnu-gospel-chime-hour', 'A gospel music journey connecting its early roots with contemporary forms.', NULL),
    -- Restless Mornings | existing export description
    (1641826, 'kgnu', 'kgnu-restless-mornings', 'A varied early-morning freeform selection from newer DJs developing their on-air craft.', NULL),
    -- 30 Years of Nonsense | existing export description
    (1641863, 'cfrc', 'cfrc-30-years-of-nonsense', 'An informal music-and-story programme in which Shari and Terry share memories and music from three decades with playful banter.', NULL),
    -- Wild Horses | existing export description
    (1641864, 'cfrc', 'cfrc-wild-horses', 'Country and folk music, combining established standards with newer discoveries.', NULL),
    -- What\'s On? | existing export description
    (1641865, 'cfrc', 'cfrc-what-s-on', 'A changing mix of old and new music across genres, with fresh selections each week.', NULL),
    -- Weird Fishes | https://radio.cfrc.ca/programs/396
    (1641866, 'cfrc', 'cfrc-weird-fishes', 'An indie and alternative music show exploring rock, post-punk and neofolk through a playful fish-matching theme.', NULL),
    -- Way Back With Johnny Woodlock (The Way Back Country Jamboree) | existing export description
    (1641867, 'cfrc', 'cfrc-way-back-with-johnny-woodlock-the-way-back-country-jamboree', 'A nostalgic country and vintage music programme celebrating earlier generations'' songs, personalities and memories, with storytelling and lighthearted commentary.', NULL),
    -- Warigari | existing export description
    (1641868, 'cfrc', 'cfrc-warigari', 'An exploration of the East Asian music scene, including 1980s Korean music, Taiwanese shoegaze, Japanese vocaloid and indie release news.', NULL),
    -- The Maple Forge | existing export description
    (1641869, 'cfrc', 'cfrc-the-maple-forge', 'Heavy music from Canada, focusing on metal and heavy alternative rock.', NULL),
    -- The Final Vinyl | existing export description
    (1641870, 'cfrc', 'cfrc-the-final-vinyl', 'A vinyl-oriented music show playing records across styles.', NULL),
    -- The Charts | existing export description
    (1641871, 'cfrc', 'cfrc-the-charts', 'A countdown of fifteen new Canadian independent albums from the national campus-radio charts, covering indie pop, rock, folk, electronic music, punk and metal.', NULL),
    -- The Black Alternative | existing export description
    (1641872, 'cfrc', 'cfrc-the-black-alternative', 'Alternative music by Black, Indigenous and other artists of colour, foregrounding artists carving out space outside conventional industry expectations.', NULL),
    -- Swing Swang Swung | existing export description
    (1641873, 'cfrc', 'cfrc-swing-swang-swung', 'A jazz music programme featuring selections to accompany the weekend.', NULL),
    -- Stoke | existing export description
    (1641874, 'cfrc', 'cfrc-stoke', 'Nostalgic themed playlists of indie, alternative rock and new wave, with musical discoveries and occasional guests.', NULL),
    -- Salt Water Music | existing export description
    (1641875, 'cfrc', 'cfrc-salt-water-music', 'Music from Canada''s East Coast, spanning diverse genres and performers.', NULL),
    -- Salt Licked in Rapture | existing export description
    (1641876, 'cfrc', 'cfrc-salt-licked-in-rapture', 'An emotionally intense and thematic mix of music and poetry emphasizing enigmatic outsider artists, dreamlike atmospheres, melancholy, alienation and yearning.', NULL),
    -- Release Radar Rundown | existing export description
    (1641877, 'cfrc', 'cfrc-release-radar-rundown', 'A genre-spanning showcase of recently released singles from musicians and bands in the Kingston area.', NULL),
    -- Queen\'s Law Hour | existing export description
    (1641878, 'cfrc', 'cfrc-queen-s-law-hour', 'Alternating legal discussion podcasts exploring current issues in Canadian law, legal scholarship and the intersection of legislation with culture, featuring expert guests.', NULL),
    -- Punk is Dead | https://radio.cfrc.ca/programs/337
    (1641879, 'cfrc', 'cfrc-punk-is-dead', 'Punk rock, post-punk, grunge and hardcore, with a rebellious attitude.', NULL),
    -- Proof of Concept | existing export description
    (1641880, 'cfrc', 'cfrc-proof-of-concept', 'An exploration of indie music subgenres and the places, people and circumstances that shape them.', NULL),
    -- Prison Radio / Calls from Home | existing export description
    (1641881, 'cfrc', 'cfrc-prison-radio-calls-from-home', 'Community radio linking incarcerated people with friends and loved ones outside through messages, letters, recordings and song requests.', NULL),
    -- Power Hour | https://radio.cfrc.ca/programs/331
    (1641882, 'cfrc', 'cfrc-power-hour', 'A loud, headbanging selection of rock, hard rock and metal.', NULL),
    -- Peace, Love, and Genny | existing export description
    (1641883, 'cfrc', 'cfrc-peace-love-and-genny', 'A warm, genre-crossing music show with an easygoing approach.', NULL),
    -- Pantheon | existing export description
    (1641884, 'cfrc', 'cfrc-pantheon', 'A varied music programme moving across genres and eras.', NULL),
    -- Orchestral Manoeuvres after Dark | existing export description
    (1641885, 'cfrc', 'cfrc-orchestral-manoeuvres-after-dark', 'New wave, darkwave, post-punk and electronic-adjacent music, emphasizing contemporary Canadian releases alongside early classics.', NULL),
    -- Olio | existing export description
    (1641886, 'cfrc', 'cfrc-olio', 'An unpredictable, theme-led journey through music from different eras, genres and languages, bringing obscure recordings together with familiar songs through shared moods and ideas.', NULL),
    -- Numbers with Wings | existing export description
    (1641887, 'cfrc', 'cfrc-numbers-with-wings', 'Punk and its offshoots, including power pop, post-punk, indie rock and psychedelia, with old favourites and contemporary releases. Includes new Canadian music and stories from the local music scene.', NULL),
    -- NO STATIC | existing export description
    (1641888, 'cfrc', 'cfrc-no-static', 'An eclectic music show leaning toward metal and electronic sounds, with experimental, unexpected and sometimes challenging selections alongside more familiar comforts.', NULL),
    -- Makin\' Bacon | https://radio.cfrc.ca/programs/248
    (1641889, 'cfrc', 'cfrc-makin-bacon', 'A Saturday morning music mix of rock, country and indie, including live recordings and selections connected with the local music scene.', NULL),
    -- Let It Happen | existing export description
    (1641890, 'cfrc', 'cfrc-let-it-happen', 'Indie pop and rock alongside familiar classics, with a laid-back, nostalgic alternative-music sensibility.', NULL),
    -- Into the Darkness | https://radio.cfrc.ca/programs
    (1641891, 'cfrc', 'cfrc-into-the-darkness', 'A journey through throwback sounds, reggae, calypso, alternative hip-hop and music from the vinyl era. Guest DJs and artists occasionally join the programme.', NULL),
    -- Indie Wakeup Call | existing export description
    (1641892, 'cfrc', 'cfrc-indie-wakeup-call', 'A lively morning mix of indie music, especially new Canadian releases, with rotating hosts, conversation and a brief update on local news.', NULL),
    -- I\'ll Try Anything Once | existing export description
    (1641893, 'cfrc', 'cfrc-i-ll-try-anything-once', 'A discovery-oriented music show exploring a different niche genre each episode, from Midwest emo to dream pop and other less familiar styles.', NULL),
    -- Happy Town | existing export description
    (1641894, 'cfrc', 'cfrc-happy-town', 'Traditional acoustic music, including old-time tunes, bluegrass and gospel, in an intimate setting featuring live performances by Kingston-area musicians.', NULL),
    -- Future Classics | existing export description
    (1641895, 'cfrc', 'cfrc-future-classics', 'An exploration of the history and evolution of indie, alternative and rock music, with stories about influential songs, their subgenres and the musicians behind them.', NULL),
    -- Folk Everything | existing export description
    (1641896, 'cfrc', 'cfrc-folk-everything', 'A wide-ranging folk music show with local and visiting musicians in conversation, exploring the many styles and traditions within folk.', NULL),
    -- Finding a Voice | https://radio.cfrc.ca/programs/69; https://findingavoiceoncfrcfm.wordpress.com/
    (1641897, 'cfrc', 'cfrc-finding-a-voice', 'Poetry and spoken word from Kingston and beyond, featuring recorded readings, literary events and conversations with authors and other speakers.', 'https://findingavoiceoncfrcfm.wordpress.com/'),
    -- Earworm | existing export description
    (1641898, 'cfrc', 'cfrc-earworm', 'A cross-generational and cross-genre collection of catchy, memorable tunes.', NULL),
    -- DJ Smooth Mix\'s Monday Night Vibes | existing export description
    (1641899, 'cfrc', 'cfrc-dj-smooth-mix-s-monday-night-vibes', 'DJ mixes of soca, Afrobeat and Caribbean music, with an upbeat, dance-oriented flavour.', NULL),
    -- Dark Side of the Tune | existing export description
    (1641900, 'cfrc', 'cfrc-dark-side-of-the-tune', 'A journey into the darker corners of alternative music: gothic rock, darkwave, pop punk, synthpop and metal, blending familiar tracks with underground and newly released sounds.', NULL),
    -- Dark Glasses | existing export description
    (1641901, 'cfrc', 'cfrc-dark-glasses', 'A broad survey of jazz history, from big bands and bebop to cool jazz, fusion and avant-garde, with commentary and emerging Canadian artists. Also ventures into blues, folk, indie and classic rock.', NULL),
    -- Dance Floor Dispatch | existing export description
    (1641902, 'cfrc', 'cfrc-dance-floor-dispatch', 'Dance music spanning electronic sounds, house and disco, chosen for a dance-floor atmosphere.', NULL),
    -- Circadian Rhythm | existing export description
    (1641903, 'cfrc', 'cfrc-circadian-rhythm', 'Indie and alternative music with excursions into pop, folk, R&B and rock, combining new discoveries and familiar songs, sometimes around a theme.', NULL),
    -- CFRC Club Takeover | existing export description
    (1641904, 'cfrc', 'cfrc-cfrc-club-takeover', 'Queen''s University student groups and Kingston community organisations take over the airwaves to share their activities, upcoming events and their own playlists.', NULL),
    -- Campus Beat | https://podcast.cfrc.ca/podcasts/campusbeat/
    (1641905, 'cfrc', 'cfrc-campus-beat', 'News and interviews from Queen''s University and Kingston, covering student life, campus initiatives, university issues, community events and local perspectives.', NULL),
    -- Bright Side of the Poo | existing export description
    (1641906, 'cfrc', 'cfrc-bright-side-of-the-poo', 'An offbeat comedy and music programme that uses absurd clown philosophy to explore identity and existential questions, with playful, irreverent commentary and eclectic music.', NULL),
    -- Basement Noise | https://radio.cfrc.ca/programs
    (1641907, 'cfrc', 'cfrc-basement-noise', 'An alternative-leaning mix of indie, post-punk and pop punk, with overlooked tracks, throwbacks and recent favourites.', NULL),
    -- Bangerz | existing export description
    (1641908, 'cfrc', 'cfrc-bangerz', 'An energetic mix of current songs and familiar hits across pop, rock, EDM and jazz, selected for a Saturday-night atmosphere.', NULL),
    -- A Working Knowledge | existing export description
    (1641909, 'cfrc', 'cfrc-a-working-knowledge', 'A wide-ranging alternative selection of indie, experimental and electronic music, threaded with post-punk and soul.', NULL),
    -- Alternatively Hip | https://radio.cfrc.ca/programs/398
    (1641910, 'cfrc', 'cfrc-alternatively-hip', 'Alternative and indie rock, featuring album deep cuts, overlooked tracks, longtime favourites and new discoveries.', NULL),
    -- AllTunes | https://radio.cfrc.ca/programs
    (1641911, 'cfrc', 'cfrc-alltunes', 'A mix of alternative music, indie pop and post-punk.', NULL),
    -- Aboriginal Voices | existing export description
    (1641912, 'cfrc', 'cfrc-aboriginal-voices', 'Indigenous music alongside interviews and discussion of Indigenous issues of local and national significance.', NULL),
    -- BAÏLE avec MAÏA | https://www.rinse.fm/episodes/ba%C3%AFle-avec-ma%C3%AFa-06-06-2025-1600
    (1641913, 'rinse-france', 'rinse-france-baile-avec-maia', 'A dancefloor mix centered on Brazilian baile funk and its intersections with contemporary club and broken-beat sounds.', NULL),
    -- 2-Steppers | existing export description
    (1641914, 'rinse-france', 'rinse-france-2-steppers', 'A crew of French UK garage record collectors share energetic sets and deep discoveries from the genre.', NULL),
    -- Kaleidoscope | existing export description
    (1641915, '4zzz', '4zzz-kaleidoscope', 'A variety-oriented music selection aiming to appeal to listeners with different musical tastes.', NULL),
    -- Valley Of Death | existing export description
    (1641916, '4zzz', '4zzz-valley-of-death', 'Metal from around the world with interviews featuring local, Australian and international bands.', NULL),
    -- Rusted Satellites | existing export description
    (1641917, '4zzz', '4zzz-rusted-satellites', 'Ambient, instrumental and experimental music from Australia and beyond, including occasional live performances.', NULL),
    -- WorldBeat | existing export description
    (1641918, '4zzz', '4zzz-worldbeat', 'Global music discoveries spanning traditional and contemporary sounds, with selections from Africa, Europe, Asia and beyond.', NULL),
    -- Blow Up Radio | existing export description
    (1641919, '4zzz', '4zzz-blow-up-radio', 'A celebration of mod culture through 1960s R&B, mod jazz, Northern soul, scooter culture and period fashion.', NULL),
    -- Smoke Em If You Got Em | existing export description
    (1641920, '4zzz', '4zzz-smoke-em-if-you-got-em', 'Charlie and Liz explore fears of an imminent apocalypse through interviews about preparing for disaster, spirituality, virtual reality and finding hope and community amidst uncertainty.', NULL),
    -- Only Human | https://linktr.ee/onlyhuman102.1
    (1641921, '4zzz', '4zzz-only-human', 'Disability-led community radio covering disability experiences and social justice issues.', 'https://linktr.ee/onlyhuman102.1'),
    -- The Jazz Show | existing export description
    (1641922, '4zzz', '4zzz-the-jazz-show', 'A modern jazz program spanning solo performances, trios, small ensembles, big bands and vocalists, with thematic programs and occasional artist interviews.', NULL),
    -- Goldilocks Folk | existing export description
    (1641923, '4zzz', '4zzz-goldilocks-folk', 'An acoustic and roots-oriented selection spanning folk, blues, reggae, country, Americana, funk and groove, plus local gig suggestions.', NULL),
    -- Squeaky Chairs | https://www.4zzzfm.org.au/program/squeaky-chairs
    (1641924, '4zzz', '4zzz-squeaky-chairs', 'An easygoing Sunday-morning mix of indie, alternative and eclectic music, highlighting Australian and Brisbane artists.', NULL),
    -- Sunday Morning Coming Down | https://4zzz.au/program/sunday-morning-coming-down
    (1641925, '4zzz', '4zzz-sunday-morning-coming-down', 'An overnight music variety show with rotating broadcasters, including local Australian indie and alternative selections and personal commentary.', NULL),
    -- The Soundtrack Show | existing export description
    (1641926, '4zzz', '4zzz-the-soundtrack-show', 'Joe explores film, TV and musical-comedy soundtracks across genres including punk, blues, metal and rock and roll.', NULL),
    -- Ska Trek | https://www.4zzz.org.au/program/ska-trek
    (1641928, '4zzz', '4zzz-ska-trek', 'Ska, rocksteady, dub, reggae and dancehall from the 1960s onward, with music news, interviews and commentary from the worldwide ska community.', 'https://www.facebook.com/skatrek4zzz'),
    -- Heyday | existing export description
    (1641929, '4zzz', '4zzz-heyday', 'Nostalgia for the 1980s alternative music scene, featuring vintage and similarly styled new records and a focus on Brisbane''s music history.', NULL),
    -- Indigi-Briz | existing export description
    (1641930, '4zzz', '4zzz-indigi-briz', 'First Nations-oriented news, political discussion, music and community events relevant to Aboriginal and Torres Strait Islander listeners in Brisbane.', NULL),
    -- Exit Stage Zed | existing export description
    (1641931, '4zzz', '4zzz-exit-stage-zed', 'An upbeat focus on Brisbane''s local music and culture with interviews, music and informal banter.', NULL),
    -- Soul-Jah Sistars | https://4zzz.org.au/program/soul-jah-sistars
    (1641932, '4zzz', '4zzz-soul-jah-sistars', 'Radio by First Nations women and their allies, spotlighting First Nations musical artists and community voices.', NULL),
    -- Kids With Class Kicking Arse | https://4zzz.org.au/program/kids-with-class-kicking-arse/2025-12-06%2010%3A00%3A00/
    (1641933, '4zzz', '4zzz-kids-with-class-kicking-arse', 'Friends share lively banter and selections ranging through punk, rock and Australian alternative music.', NULL),
    -- Ballzzz in the Air | existing export description
    (1641934, '4zzz', '4zzz-ballzzz-in-the-air', 'An irreverent, lighthearted discussion of sports, athletes, personalities and events in Brisbane and beyond.', NULL),
    -- Carousel | existing export description
    (1641935, '4zzz', '4zzz-carousel', 'An eclectic morning mix of music spanning much of the past 120 years.', NULL),
    -- Hey Ho Let\'s Go | https://4zzz.org.au/program/hey-ho-let-s-go
    (1641937, '4zzz', '4zzz-hey-ho-let-s-go', 'Late-night punk and hard rock to keep listeners energized.', 'https://www.facebook.com/heyholetsgo.on4zzz102.1fm'),
    -- Blunt | https://www.4zzz.au/programs
    (1641938, '4zzz', '4zzz-blunt', 'An alternative and punk-oriented Friday-night mix with Ian and Traci, featuring eclectic selections.', NULL),
    -- Electric Crush | existing export description
    (1641939, '4zzz', '4zzz-electric-crush', 'Electronic dance music without genre or geographic limitations.', NULL),
    -- The Chart Show | existing export description
    (1641940, '4zzz', '4zzz-the-chart-show', 'A roundup of 4ZZZ''s 20 most-played artists each week with community radio chart highlights from around the world.', NULL),
    -- Subterranea | existing export description
    (1641941, '4zzz', '4zzz-subterranea', 'Vintage and contemporary garage rock, psychedelia and 1960s go-go music from Australian and international independent artists.', NULL),
    -- The Rewind Line | https://4zzz.au/program/the-rewind-line
    (1641943, '4zzz', '4zzz-the-rewind-line', 'A nostalgia-driven mix pairing past music with fresh tracks that echo it, including trip-hop and related alternative sounds.', NULL),
    -- Paradigm Shift | https://www.4zzz.org.au/program/paradigm-shift
    (1641944, '4zzz', '4zzz-paradigm-shift', 'Discussion challenging social assumptions and oppression while exploring justice, solidarity, sustainability and alternative ways of living.', 'https://www.facebook.com/PShiftonZed/'),
    -- Friday Neon | existing export description
    (1641945, '4zzz', '4zzz-friday-neon', 'A relaxed blend of music and guest discussions covering the arts, music, social issues and whatever is on their minds.', NULL),
    -- this! | existing export description
    (1641947, '4zzz', '4zzz-this', 'An upbeat power-pop, punk and rock-and-roll selection with occasional event announcements.', NULL),
    -- Alchemist\'s Kitchen | existing export description
    (1641948, '4zzz', '4zzz-alchemist-s-kitchen', 'A preview of local weekend events and a music mix connecting Brisbane and Brighton.', NULL),
    -- Ozone | existing export description
    (1641949, '4zzz', '4zzz-ozone', 'A sociocultural variety show combining music with discussion and creative work in art, film, poetry and radio drama.', NULL),
    -- Pale Interior | existing export description
    (1641950, '4zzz', '4zzz-pale-interior', 'Conversations about philosophy, critical theory and other topics paired with DIY music, screamo and local artists.', NULL),
    -- Pass The Aux! | existing export description
    (1641951, '4zzz', '4zzz-pass-the-aux', 'A selection of hip-hop, R&B and electronic music.', NULL),
    -- Film Club | existing export description
    (1641952, '4zzz', '4zzz-film-club', 'Lively discussion of new films, interviews and guest reviews, plus film-related events and news in Brisbane and internationally.', NULL),
    -- Zed Games | https://www.zedgamesau.net/about
    (1641953, '4zzz', '4zzz-zed-games', 'Independent gaming news, reviews, community discussion and gaming culture.', 'https://www.zedgamesau.net/about'),
    -- The Brown Couch | https://www.thebrowncouch.com/
    (1641954, '4zzz', '4zzz-the-brown-couch', 'An irreverent variety show featuring primarily local music, listener requests and dedications, and playful segments about cooking and fishing.', 'https://www.thebrowncouch.com/'),
    -- From The Roots | existing export description
    (1641955, '4zzz', '4zzz-from-the-roots', 'A warm, relaxed folk and acoustic music show with storytelling and friendly chats.', NULL),
    -- Talking Zeds | https://www.4zzzfm.org.au/program/talking-zeds
    (1641956, '4zzz', '4zzz-talking-zeds', 'A rotating cast of 4ZZZ announcers shares music and community-oriented content, with a varied format.', NULL),
    -- Radio Reversal | https://www.radioreversal.org/
    (1641957, '4zzz', '4zzz-radio-reversal', 'A witty, thoughtful examination of everyday life through political history and theory, grassroots resistance, organizing and activism, with thematic music and local artists.', 'https://www.radioreversal.org/'),
    -- Alphabet Soup | existing export description
    (1641958, '4zzz', '4zzz-alphabet-soup', 'A playful alphabetical music mix: each show features songs or artists beginning with the chosen letter, spanning new alternative music, local artists and classics.', NULL),
    -- Crack of Sparrows | existing export description
    (1641959, '4zzz', '4zzz-crack-of-sparrows', 'Country music with a distinctly twangy sound.', NULL),
    -- RandomiZZZed Extended/Wake Up! | existing export description
    (1641960, '4zzz', '4zzz-randomizzzed-extended-wake-up', 'An overnight mix drawing from the station''s archive and music submissions, followed by a varied early-morning selection and information.', NULL),
    -- RandomiZZZed | existing export description
    (1641961, '4zzz', '4zzz-randomizzzed', 'A playful mix of new finds, overlooked records from the station library, exclusive music and live guests.', NULL),
    -- No Guitars Allowed | existing export description
    (1641962, '4zzz', '4zzz-no-guitars-allowed', 'Exploratory digital music from Brisbane and around the world, with sounds that cross conventional genre boundaries.', NULL),
    -- Queer Radio | https://www.queerradio.org/
    (1641963, '4zzz', '4zzz-queer-radio', 'LGBTQIA+ community news, opinions, music and interviews, with candid discussion of sexuality and everyday life.', 'https://www.facebook.com/QRbrisbane'),
    -- Goo | existing export description
    (1641964, '4zzz', '4zzz-goo', 'Alternative music and experimental DIY sounds with a focus on youth and counterculture.', NULL),
    -- Eco Radio | https://www.4zzz.org.au/program/eco-radio
    (1641966, '4zzz', '4zzz-eco-radio', 'Environmental news and practical approaches to sustainability, with a focus on community action and ways to get involved. Topics include renewable energy and local conservation.', NULL),
    -- Know Idea | existing export description
    (1641967, '4zzz', '4zzz-know-idea', 'A science-oriented mix of music and discussion covering topics from space, technology and the environment to health, psychology and motorsport.', NULL),
    -- The Home Show | existing export description
    (1641968, '4zzz', '4zzz-the-home-show', 'Discussion about housing, homes and the issues surrounding how and where people live.', NULL),
    -- Unnecessary Knowledge | existing export description
    (1641969, '4zzz', '4zzz-unnecessary-knowledge', 'Lighthearted pop-culture conversation, unusual trivia, music old and new, and guest appearances.', NULL),
    -- Cosmic Gravy | existing export description
    (1641971, '4zzz', '4zzz-cosmic-gravy', 'A celebration of the diversity of Brisbane''s local music scene, featuring artists from across its community.', NULL),
    -- The New Zealand Show | existing export description
    (1641972, '4zzz', '4zzz-the-new-zealand-show', 'Music from New Zealand, past and present, alongside touring news and discussion of Kiwi culture, including film.', NULL),
    -- Full Of Air | existing export description
    (1641973, '4zzz', '4zzz-full-of-air', 'Electronic and dance music highlighting women, femme, queer and nonbinary artists.', NULL),
    -- Right Here, Right Now | existing export description
    (1641974, '4zzz', '4zzz-right-here-right-now', 'Live in-studio performances showcasing Brisbane''s local music community.', NULL),
    -- Brighten the Corners | existing export description
    (1641975, '4zzz', '4zzz-brighten-the-corners', 'An irreverent selection of post-punk and related sounds, with an emphasis on recent Brisbane and Australian releases.', NULL),
    -- Rhinestone Cowgirl | existing export description
    (1641976, '4zzz', '4zzz-rhinestone-cowgirl', 'Country and western music with a love of twang and cowboy sounds.', NULL),
    -- Brisbane Line | existing export description
    (1641977, '4zzz', '4zzz-brisbane-line', 'News and current affairs with a Brisbane perspective, ranging from local stories to national and international developments.', NULL),
    -- Workers Power | https://www.4zzz.org.au/program/workers-power
    (1641978, '4zzz', '4zzz-workers-power', 'An openly pro-worker discussion programme featuring trade unionists, workplace struggles, labour history and organising beyond the workplace.', NULL),
    -- Sonic Alien | existing export description
    (1641980, '4zzz', '4zzz-sonic-alien', 'A groove-driven, eclectic selection exploring musical roots and highlighting local and Australian artists, with an unpredictable spirit.', NULL),
    -- The Lost and Found | existing export description
    (1641982, '4zzz', '4zzz-the-lost-and-found', 'An eclectic journey through physical music collections, from nostalgic favourites to hardcore, alongside reflections on digital fatigue and unplugging from social media.', NULL),
    -- The HotSpot | existing export description
    (1641983, '4zzz', '4zzz-the-hotspot', 'A showcase of emerging Brisbane and Australian musicians, prioritising new discoveries from the local scene.', NULL),
    -- 4ZZZ Punk Show | existing export description
    (1641984, '4zzz', '4zzz-4zzz-punk-show', 'Punk from classic records to current releases, including pop punk, garage punk, street punk, hardcore, crust, powerviolence and grind.', NULL),
    -- Locked In | existing export description
    (1641985, '4zzz', '4zzz-locked-in', 'Letters, messages and song requests from people incarcerated in Queensland and their loved ones, providing a way to stay connected.', NULL),
    -- Megaherzzz | existing export description
    (1641988, '4zzz', '4zzz-megaherzzz', 'Intersectional feminist news, interviews and commentary alongside femme-led music from local and international artists, centring voices that are often marginalised.', NULL),
    -- Tranzmission | existing export description
    (1641989, '4zzz', '4zzz-tranzmission', 'News, events and discussion by and for trans and gender-diverse communities in Brisbane and beyond.', NULL),
    -- Culture Vultures | existing export description
    (1641990, '4zzz', '4zzz-culture-vultures', 'An irreverent First Nations perspective on culture and everyday life, with discussion of Indigenous peoples and experiences around the world.', NULL),
    -- Suffering Jukebox | existing export description
    (1641991, '4zzz', '4zzz-suffering-jukebox', 'An eclectic selection of mostly new music alongside old favourites, reviews and interviews.', NULL),
    -- True Brit! | https://kfai.org/program/truebrit/
    (1641993, 'kfai', 'kfai-true-brit', 'A lively exploration of British music, from nostalgic classics to current releases, with charts, news and commentary on UK culture and politics.', 'https://www.facebook.com/TrueBritRadio'),
    -- Glorth Radio | https://kfai.org/farewells-and-returns-happy-trails-for-east-of-here-west-of-now-glorth-radio-returns/
    (1641994, 'kfai', 'kfai-glorth-radio', 'Heavy late-night rock ranging from doom, stoner and sludge to psychedelic, progressive and retro-rock, with an irreverent sense of fun.', NULL),
    -- Big Blue Train | https://kfai.org/program/big-blue-train/
    (1641995, 'kfai', 'kfai-big-blue-train', 'An adventurous journey through roots music, including blues, retro soul and roots rock and roll.', 'https://www.facebook.com/bigbluetrain/'),
    -- R&B For HEALing & Celebration | existing export description
    (1641996, 'kfai', 'kfai-r-b-for-healing-celebration', 'R&B, blues, Southern soul, old-school funk and contemporary classics, alongside insightful conversations with musicians and community guests.', NULL),
    -- Voice Cried Softly | https://kfai.org/program/voicecriedsoftly/
    (1641997, 'kfai', 'kfai-voice-cried-softly', 'An energetic underground mix spanning experimental rock, punk, psychedelia, math rock, metal, no-wave noise, lo-fi indie and electronics across decades.', 'https://www.facebook.com/Voice-Cried-Softly-169772973158/'),
    -- Across The Board | existing export description
    (1641998, 'kfai', 'kfai-across-the-board', 'An adventurous live mixtape spanning goth, industrial, pop, new wave, glam, ambient, post-punk and movie soundtracks, with guest DJs, thematic episodes and collector discussions.', NULL),
    -- AM Drive: Lost In The Groove | existing export description
    (1641999, 'kfai', 'kfai-am-drive-lost-in-the-groove', 'A genre-crossing morning show featuring lesser-known recordings, live versions of familiar songs and conversations with studio guests.', NULL),
    -- Foreign Currency | existing export description
    (1642000, 'kfai', 'kfai-foreign-currency', 'International music exploring the relationships between rhythm, culture, tradition and social change.', NULL),
    -- Fubar Omniverse | existing export description
    (1642001, 'kfai', 'kfai-fubar-omniverse', 'An eclectic mix of funk, jazz and contemporary and traditional music with spiritual roots from around the globe, with occasional women''s sports discussion.', NULL),
    -- Corazon Latino | existing export description
    (1642002, 'kfai', 'kfai-corazon-latino', 'A lively journey through Latin American, Iberian and Latino music, from salsa, cumbia-related traditions and samba to flamenco, fado, tango, ranchera and more.', NULL),
    -- LatinoAltROCK! | existing export description
    (1642003, 'kfai', 'kfai-latinoaltrock', 'A multicultural music and talk show blending Latin alternative rock and other global and Minnesota music with discussion of soccer, immigration, news and local events.', NULL),
    -- Medicine Bundle | existing export description
    (1642004, 'kfai', 'kfai-medicine-bundle', 'Conversations about Indigenous healing, creativity and sharing gifts through art, writing, movement, wellness, language, storytelling and community connections.', NULL),
    -- Crap From The Past | https://kfai.org/program/crapfromthepast/
    (1642006, 'kfai', 'kfai-crap-from-the-past', 'Curious, irreverent exploration of pop music history and recordings, including classic rock, disco, funk and power pop, with a collector''s attention to detail.', 'https://www.crapfromthepast.com/'),
    -- Starlight Serenade | existing export description
    (1642007, 'kfai', 'kfai-starlight-serenade', 'A sophisticated, convivial selection of vocal jazz, blues, standards, show tunes, soul and funk, with a relaxed late-night dinner-party atmosphere.', NULL),
    -- AM Drive: Daybreak with Shimmer | existing export description
    (1642008, 'kfai', 'kfai-am-drive-daybreak-with-shimmer', 'A morning mix of music, interviews and lively conversation about popular culture and entertainment.', NULL),
    -- Surface Noise | https://kfai.org/program/surfacenoise/
    (1642009, 'kfai', 'kfai-surface-noise', 'An eclectic selection of deep cuts from around the world, spanning African and Caribbean music, cumbia, jazz, folk, reggae, soul, electronica and experimental sounds.', NULL),
    -- The Conversation with Al McFarlane | existing export description
    (1642011, 'kfai', 'kfai-the-conversation-with-al-mcfarlane', 'In-depth discussions with community leaders about news, public affairs and issues affecting Black communities and the wider community.', NULL),
    -- Global Beat | existing export description
    (1642012, 'kfai', 'kfai-global-beat', 'A global music journey crossing languages, cultures and traditions, with occasional commentary on current events and issues.', NULL),
    -- Freewheelin\' | existing export description
    (1642013, 'kfai', 'kfai-freewheelin', 'A free-flowing roots-music mix spanning Americana, rockabilly, blues, alt-country, rock and roll, swing, folk, Cajun and zydeco, including vintage tracks and new releases.', NULL),
    -- Disability and Progress | existing export description
    (1642014, 'kfai', 'kfai-disability-and-progress', 'Interviews and discussions on disability-related issues, with perspectives from hosts Sam Jasmine and Charlene Doll.', NULL),
    -- Fresh Fruit | existing export description
    (1642015, 'kfai', 'kfai-fresh-fruit', 'Queer community radio exploring pop culture, arts, politics, health, recovery and public affairs, with attention to trans and queer people of color and Indigenous Two-Spirit voices.', NULL),
    -- Travo Ramo Fa Fa Fa | existing export description
    (1642016, 'kfai', 'kfai-travo-ramo-fa-fa-fa', 'An exuberant late-night mix of wild rock and roll records, vinyl selections and guest interviews.', NULL),
    -- Roar of the Underground | https://kfai.org/program/roar-of-underground/
    (1642017, 'kfai', 'kfai-roar-of-the-underground', 'Underground heavy music from the Twin Cities, Midwest and beyond, highlighting new releases, live concerts and developments in the scene.', 'https://www.facebook.com/RoaroftheUnderground/'),
    -- Modern Kicks | existing export description
    (1642018, 'kfai', 'kfai-modern-kicks', 'An energetic mix of new garage rock, power pop and psychedelic rock from emerging bands.', NULL),
    -- Echo Chamber | https://kfai.org/program/echochamber/
    (1642019, 'kfai', 'kfai-echo-chamber', 'Deep roots reggae and dub from across eras, mixed with chilled club beats and other reggae styles for a bass-heavy, international sound.', 'https://www.mixcloud.com/strangedub/'),
    -- Tornado Drill | existing export description
    (1642021, 'kfai', 'kfai-tornado-drill', 'A showcase for emerging radio programmers, featuring rotating new hosts and varied programmes as they build their broadcasting experience.', NULL),
    -- House Party | existing export description
    (1642023, 'kfai', 'kfai-house-party', 'New and vintage blues, roots music and Americana, accompanied by live studio performances, interviews and news about local music events.', NULL),
    -- No Tea No Shade | existing export description
    (1642024, 'kfai', 'kfai-no-tea-no-shade', 'A culturally diverse LGBTQ+ music and entertainment programme featuring interviews and informative, respectful conversations.', NULL),
    -- Radio Pocho | existing export description
    (1642026, 'kfai', 'kfai-radio-pocho', 'A border-crossing music mix of Latin genres, tropical bass, hip-hop, jazz, soul, funk, reggae, rock and other global sounds.', NULL),
    -- International Jazz Conspiracy | existing export description
    (1642027, 'kfai', 'kfai-international-jazz-conspiracy', 'Adventurous contemporary jazz, free improvisation, avant-garde, Hindustani music, flamenco and global art music, with interviews, live sessions and occasional audio collage.', NULL),
    -- AM Drive: Cedar Sunrise | https://kfai.org/program/cedar-sunrise/
    (1642030, 'kfai', 'kfai-am-drive-cedar-sunrise', 'An eclectic morning mix ranging from Latin and Caribbean music to jazz, pop, R&B, rock and soul.', NULL),
    -- No Name In The Street | existing export description
    (1642031, 'kfai', 'kfai-no-name-in-the-street', 'A blend of politically engaged talk, music and roots and culture programming exploring social movements, current events and the intersection of culture and politics.', NULL),
    -- Dollar Bin | https://kfai.org/program/dollar-bin/
    (1642032, 'kfai', 'kfai-dollar-bin', 'Eclectic music discovery through bargain-bin records, including extended ''70s and ''80s dance tracks, smooth favourites, obscure electronica, techno and oddball releases.', 'https://fb.me/dollarbinshow'),
    -- Songs of the Soul | existing export description
    (1642033, 'kfai', 'kfai-songs-of-the-soul', 'Blues, soul, R&B, funk and jazz paired with storytelling, interviews and cultural history, tracing the African spiritual roots and enduring influence of blues music.', NULL),
    -- MSG Radio | existing export description
    (1642034, 'kfai', 'kfai-msg-radio', 'A globally curious music show rooted in the Asian diaspora, connecting musical traditions and contemporary innovations with queer histories and networks.', NULL),
    -- Write On! Radio | https://kfai.org/program/writeonradio/
    (1642035, 'kfai', 'kfai-write-on-radio', 'A literary interview programme featuring authors, editors, playwrights and poets from Minnesota and beyond, with readings and conversations about their work.', 'https://writeonradio.substack.com/'),
    -- Bonjour Minnesota | https://www.bonjourminnesota.com/
    (1642036, 'kfai', 'kfai-bonjour-minnesota', 'New music from France and the French-speaking world, interviews about local community and cultural events, and occasional live performances of French repertoire.', 'https://www.bonjourminnesota.com/'),
    -- Balkan Jamboree | existing export description
    (1642037, 'kfai', 'kfai-balkan-jamboree', 'A celebration of Balkan musical and cultural traditions, highlighting the diversity of regional music including the often-underrepresented contributions of Roma musicians.', NULL),
    -- Heavy Rotation | existing export description
    (1642038, 'kfai', 'kfai-heavy-rotation', 'Rotating veteran DJs present hugely varied selections ranging from pop, rock and country to jazz, blues, gospel, classical, avant-garde and unusual recordings.', NULL),
    -- Sonic Pleasure | existing export description
    (1642039, 'kfai', 'kfai-sonic-pleasure', 'Rock, garage rock, psychedelia and electronic fusion selected from music scenes around the world.', NULL),
    -- AM Drive: Big Moondays | existing export description
    (1642040, 'kfai', 'kfai-am-drive-big-moondays', 'A gentle Monday morning music and reflection programme with uplifting affirmations and attention to natural rhythms.', NULL),
    -- Rocket Ship Ska Trip | existing export description
    (1642041, 'kfai', 'kfai-rocket-ship-ska-trip', 'A playful, retro-futuristic mix of traditional and modern ska, rocksteady, space-age lounge, Latin jazz, exotica, electronic oddities and big-band sounds.', NULL),
    -- The No Stress Express | existing export description
    (1642042, 'kfai', 'kfai-the-no-stress-express', 'A relaxed international music show bringing together diverse sounds from around the globe without strict themes or genre boundaries.', NULL),
    -- Minneculture Presents | existing export description
    (1642043, 'kfai', 'kfai-minneculture-presents', 'Rotating monthly programmes featuring stories of Minnesota history and culture, local artist interviews, the everyday lives of trans Twin Cities residents and youth community leadership.', NULL),
    -- Upside Down | existing export description
    (1642044, 'kfai', 'kfai-upside-down', 'An adventurous exploration of underheard, independent and occasionally mysterious music from different eras and regions.', NULL),
    -- Bop Street | existing export description
    (1642045, 'kfai', 'kfai-bop-street', 'A nostalgic journey into 1940s and 1950s R&B, blues shouters, saxophone-driven sounds, vocal harmonies and powerful women in rhythm and blues.', NULL),
    -- Beats, Rhymes and Democracy | existing export description
    (1642046, 'kfai', 'kfai-beats-rhymes-and-democracy', 'An in-depth examination of contemporary social and political issues through the perspectives and culture of hip-hop.', NULL),
    -- Health Notes | existing export description
    (1642047, 'kfai', 'kfai-health-notes', 'Community discussions of nutrition, mental and emotional wellness, spirituality and the political dimensions of health.', NULL),
    -- MSP Sound | existing export description
    (1642048, 'kfai', 'kfai-msp-sound', 'A showcase of music from Minnesota''s local music scene.', NULL),
    -- Spin with Cyn | existing export description
    (1642049, 'kfai', 'kfai-spin-with-cyn', 'Punk, post-punk, indie rock, psychedelic, garage and funk selections from across decades, highlighting new local music and inviting music community guests to share favourites and stories.', NULL),
    -- Century Song | existing export description
    (1642050, 'kfai', 'kfai-century-song', 'A wide-ranging exploration of traditional sacred, secular and ritual music worldwide, including classical Asian and Middle Eastern traditions, Indigenous music, folk dance and throat singing.', NULL),
    -- Wave Project | existing export description
    (1642051, 'kfai', 'kfai-wave-project', 'A public-access programme featuring different community members presenting their own music, poetry, ideas, opinions and conversations.', NULL),
    -- African Rhythms | existing export description
    (1642053, 'kfai', 'kfai-african-rhythms', 'A musical journey through the diverse sounds of Africa and its diaspora.', NULL),
    -- Root Of All Evil | https://kfai.org/program/rootofallevil/
    (1642054, 'kfai', 'kfai-root-of-all-evil', 'A forceful, long-running independent metal showcase, spanning classic heavy metal, thrash, death, grind, doom, black, power and progressive metal, with Minnesota artists in the mix.', 'https://www.facebook.com/rootofallevilKFAI'),
    -- Just Passing Through | https://kfai.org/program/just-passing-through/
    (1642055, 'kfai', 'kfai-just-passing-through', 'An exploratory journey through eclectic experimental music, drone, free jazz, sludge and heavier psychedelic sounds.', NULL),
    -- Eritrean Community Radio | existing export description
    (1642057, 'kfai', 'kfai-eritrean-community-radio', 'News, community events and culturally rooted music for the Eritrean diaspora, covering Minnesota, Eritrea and the wider Horn of Africa.', NULL),
    -- Voices Of Ethiopia | existing export description
    (1642058, 'kfai', 'kfai-voices-of-ethiopia', 'Locally produced news, music and cultural programming from Ethiopia and East Africa.', NULL),
    -- Voice Of Oromiyaa | existing export description
    (1642059, 'kfai', 'kfai-voice-of-oromiyaa', 'News, discussion, music, cultural history and Oromo-language programming exploring the lives and concerns of Oromo people in the Twin Cities.', NULL),
    -- Healing In The Mix | existing export description
    (1642060, 'kfai', 'kfai-healing-in-the-mix', 'A smooth, uplifting blend of musical genres and soulful rhythms, selected to encourage reflection and personal growth.', NULL),
    -- I LOVE YOU MINNEAPOLIS! | existing export description
    (1642061, 'kfai', 'kfai-i-love-you-minneapolis', 'Interviews and candid conversations reflecting residents'' complex relationships with Minneapolis and St. Paul, exploring the cities'' strengths, difficulties and community life.', NULL),
    -- Modern Hmong Girl | https://kfai.org/program/modern-hmong-girl/
    (1642062, 'kfai', 'kfai-modern-hmong-girl', 'Authentic conversations and storytelling from Hmong women, exploring bicultural identity, gender roles, generational expectations, healing and personal growth.', 'https://linktr.ee/modernhmonggirl'),
    -- Filipino-American National News | existing export description
    (1642063, 'kfai', 'kfai-filipino-american-national-news', 'Filipino and Filipino-American news, community events, music, social and political debates, and interviews with artists, leaders and community members.', NULL),
    -- Sound Affects: A Radio Playground | existing export description
    (1642064, 'kfai', 'kfai-sound-affects-a-radio-playground', 'An imaginative audio theatre programme devoted to radio drama and storytelling through sound.', NULL),
    -- Mostly Jazz | existing export description
    (1642066, 'kfai', 'kfai-mostly-jazz', 'A jazz programme tracing the genre from classic recordings to bebop and later developments.', NULL),
    -- Sound Verite Radio | existing export description
    (1642067, 'kfai', 'kfai-sound-verite-radio', 'A blend of vintage, modern and forward-looking jazz, soul, reggae, hip-hop, global music and beats, with local artists in the mix.', NULL),
    -- Sabados Alegres | existing export description
    (1642068, 'kfai', 'kfai-sabados-alegres', 'An upbeat music programme featuring a selection of Tejano recordings.', NULL),
    -- Caribbean Jam | existing export description
    (1642069, 'kfai', 'kfai-caribbean-jam', 'Caribbean music including lovers rock, dancehall reggae, calypso and soca, paired with regional news and cultural information.', NULL),
    -- Weekend on Demand | existing export description
    (1642070, 'kfai', 'kfai-weekend-on-demand', 'A listener-driven music programme combining recent releases with audience requests and interactive discussion of the playlist.', NULL),
    -- Temposphere | existing export description
    (1642071, 'kfai', 'kfai-temposphere', 'An eclectic electronic music mix bringing together new, older, overlooked and emerging artists.', NULL),
    -- Strictly Butter | existing export description
    (1642073, 'kfai', 'kfai-strictly-butter', 'Live DJ mixes combining deep experimental techno, leftfield house, ambient and other dub-influenced psychedelic electronic sounds.', NULL),
    -- Historias que Abrazan | existing export description
    (1642075, 'uchile', 'uchile-historias-que-abrazan', 'A Spanish-language radio theatre programme presenting dramatized stories.', NULL),
    -- A tu salud | https://radio.uchile.cl/vuelve-a-escuchar/a-tu-salud/; https://radio.uchile.cl/2020/12/02/nuestro-programa-a-tu-salud-inaugura-ciclo-especial-salud-y-constitucion/
    (1642076, 'uchile', 'uchile-a-tu-salud', 'A Spanish-language interview and discussion programme exploring health, dentistry, scientific research, public health policy and the right to health.', NULL),
    -- Estilo Nacional | existing export description
    (1642077, 'uchile', 'uchile-estilo-nacional', 'A Chilean music programme exploring contemporary trends, melodies and creators that have shaped the country''s musical history.', NULL),
    -- Bé. | https://www.rinse.fm/channels/france?showID=34289
    (1642082, 'rinse-france', 'rinse-france-be', 'A selection of Afrobeats, jazz and soul.', NULL),
    -- Bambi | existing export description
    (1642083, 'rinse-france', 'rinse-france-bambi', 'A spacey, varied dance mix blending techno, house, breaks and trance with influences from different eras of rave culture.', NULL),
    -- Azamat B. | https://www.rinse.fm/shows/azamat-b-2
    (1642085, 'rinse-france', 'rinse-france-azamat-b', 'Unpredictable sets that range across techno, UK garage, bass, Chicago house and R&B.', NULL),
    -- Astrønne | existing export description
    (1642087, 'rinse-france', 'rinse-france-astronne', 'Layered vocal harmonies and experimental R&B intertwine with folk, jazz, alternative soul, ambient music and griot traditions.', NULL),
    -- Amor Satyr | https://a4system.com/projects/amor-satyr
    (1642088, 'rinse-france', 'rinse-france-amor-satyr', 'High-energy, rhythmically varied rave sets spanning tribal techno, jungle, juke, baile funk and dembow.', NULL),
    -- Couvre x Chefs | existing export description
    (1642089, 'rinse-france', 'rinse-france-couvre-x-chefs', 'A platform spotlighting emerging club music through DJ selections and electronic music discovery.', NULL),
    -- Cosmic Neman | https://www.rinse.fm/shows/cosmic-neman
    (1642090, 'rinse-france', 'rinse-france-cosmic-neman', 'Adventurous music selections ranging from trance and dance records to jazz-inflected grooves and experimental sound.', NULL),
    -- Coffintexts | https://www.minor-am.com/roster/coffintexts
    (1642091, 'rinse-france', 'rinse-france-coffintexts', 'An unpredictable club mix exploring Miami bass, house, tribal rhythms and techno, with a strong focus on groove.', NULL),
    -- Charlie 3000 | existing export description
    (1642092, 'rinse-france', 'rinse-france-charlie-3000', 'Independent and experimental electronic music, including ambient, IDM, bass and breaks from lesser-known artists; occasional guest selections.', NULL),
    -- carin kelly | https://www.rinse.fm/shows/carin-kelly
    (1642093, 'rinse-france', 'rinse-france-carin-kelly', 'Fast-moving rhythmic selections weaving through drum and bass, ghetto house, dubstep, techno, bass music and rap.', NULL),
    -- Camion Bazar | https://evasionfestival.com/programmation/camion-bazar/
    (1642094, 'rinse-france', 'rinse-france-camion-bazar', 'DJ duo Benedetta and Romain select underground dance records ranging from deep and tribal techno to house, minimal and electro.', NULL),
    -- Broodoo Ramses | https://www.insomniac.com/music/artists/broodoo-ramses/
    (1642095, 'rinse-france', 'rinse-france-broodoo-ramses', 'A genre-crossing club mix drawing on footwork, baile funk, voguing and Black and queer dance music traditions.', NULL),
    -- Boukan Records | https://www.rinse.fm/shows/boukan-records
    (1642096, 'rinse-france', 'rinse-france-boukan-records', 'A Cergy-based label spotlights adventurous guests and club music spanning Afrobeats, amapiano, bass and broken beats.', NULL),
    -- Flegon | https://www.rinse.fm/shows/flegon
    (1642097, 'rinse-france', 'rinse-france-flegon', 'A record collective explores the dancefloor''s emotional extremes, moving through house, breakbeat, French touch and experimental selections.', NULL),
    -- Fiona Zanetti | https://fionazanetti.bandcamp.com/
    (1642098, 'rinse-france', 'rinse-france-fiona-zanetti', 'Bouncy, driving dance mixes exploring house music''s progressive, trance-inflected and rave-oriented forms.', 'https://fionazanetti.bandcamp.com/'),
    -- Feadz | existing export description
    (1642099, 'rinse-france', 'rinse-france-feadz', 'An eclectic DJ mix traversing hip-hop and electronic music from different eras.', NULL),
    -- ey.rah | https://www.rinse.fm/shows/eyrah
    (1642100, 'rinse-france', 'rinse-france-ey-rah', 'Powerful bass-led mixes blending UK funky, percussive club music, breakbeat and techno.', NULL),
    -- Élise Massoni | https://futursproches.fr/elisemassoni/
    (1642101, 'rinse-france', 'rinse-france-elise-massoni', 'Techno selections combining classic influences and modern, introspective sounds with an emphasis on tension and release.', NULL),
    -- ElectrAfrique | existing export description
    (1642102, 'rinse-france', 'rinse-france-electrafrique', 'Dance music from African and Caribbean scenes, including amapiano, Afrobeats, soulful grooves, Tanzanian singeli and Haitian rara tech.', NULL),
    -- Eclipse Tribez | https://www.rinse.fm/episodes/eclipse-tribez-25-08-2023-2300
    (1642103, 'rinse-france', 'rinse-france-eclipse-tribez', 'The Brussels label showcases adventurous bass music and UK garage influences, often highlighting emerging Belgian artists.', NULL),
    -- Doline | https://www.rinse.fm/shows/doline
    (1642104, 'rinse-france', 'rinse-france-doline', 'Hypnotic electronic mixes spanning ambient, bass, trance, downtempo and experimental textures.', NULL),
    -- Izzy Lindqwister | existing export description
    (1642105, 'rinse-france', 'rinse-france-izzy-lindqwister', 'An enthusiastic exploration of Jamaican music culture through dub processing, vocals and riddims.', NULL),
    -- Ifeoluwa | https://www.rinse.fm/shows/ifeoluwa | https://www.rinse.fm/episodes/ifeoluwa-16-11-2022-0200
    (1642106, 'rinse-france', 'rinse-france-ifeoluwa', 'Tears in the Club moves between experimental dance music, leftfield techno, dubstep, grime and contrasting guest selections.', NULL),
    -- Hyas | https://www.rinse.fm/shows/hyas
    (1642107, 'rinse-france', 'rinse-france-hyas', 'An energetic and varied mix of house, techno, garage, bass and footwork, sometimes with a jazzy focus and guest DJs.', NULL),
    -- Human Disease Network | existing export description
    (1642108, 'rinse-france', 'rinse-france-human-disease-network', 'A-Sim''s label playfully combines house, electro and techno into adventurous hybrid electronic music.', NULL),
    -- HORS-SOL | https://www.rinse.fm/shows/hors-sol | https://www.rinse.fm/episodes/hors-sol-26-01-2026-1800
    (1642109, 'rinse-france', 'rinse-france-hors-sol', 'The Parisian party collective presents euphoric, immersive dance mixes spanning trance, progressive house and techno.', NULL),
    -- honeymel | existing export description
    (1642110, 'rinse-france', 'rinse-france-honeymel', 'A mellow, jazz-connected music selection encompassing R&B, neo-soul, boogie and funk.', NULL),
    -- Hey Bony | existing export description
    (1642111, 'rinse-france', 'rinse-france-hey-bony', 'An Afro-Caribbean and global club mix bringing together dancehall, baile funk, Afrobeats, zouk, kompa and hip-hop.', NULL),
    -- Hewan Aman | existing export description
    (1642112, 'rinse-france', 'rinse-france-hewan-aman', 'Organic, percussion-driven electronic sounds and techno with a hypnotic, trance-inducing feel.', NULL),
    -- Hadj Sameer | https://www.rinse.fm/shows/hadj-sameer
    (1642113, 'rinse-france', 'rinse-france-hadj-sameer', 'A record digger pulls together African and Middle Eastern musical influences, jazz and disco, alongside house, techno, bass and jungle.', NULL),
    -- La Sunday Abidjan | https://www.rinse.fm/shows/la-sunday-abidjan-3
    (1642114, 'rinse-france', 'rinse-france-la-sunday-abidjan', 'A celebration of Abidjan and West African DJs, ranging from hip-hop, soul and old-school records to coupé-décalé and contemporary African dance music.', NULL),
    -- La Passe D avec Armel Bizzman | existing export description
    (1642115, 'rinse-france', 'rinse-france-la-passe-d-avec-armel-bizzman', 'An eclectic, deliberately surprising DJ selection that draws on broad musical influences and shifts between styles.', NULL),
    -- La Mamie\'s | existing export description
    (1642116, 'rinse-france', 'rinse-france-la-mamie-s', 'Vinyl-loving DJ collective shares free-spirited party selections.', NULL),
    -- LA CREOLE | existing export description
    (1642117, 'rinse-france', 'rinse-france-la-creole', 'A carnival-spirited celebration of Creole culture, combining Jamaican sound-system influences, underground electronic club music and vogue beats.', NULL),
    -- La Connect’ avec Le Kaiju | https://www.rinse.fm/shows/la-connect-avec-le-kaiju
    (1642118, 'rinse-france', 'rinse-france-la-connect-avec-le-kaiju', 'The collective explores the younger French and Parisian queer scenes through experimental electronic music, bass and genre-crossing guest mixes.', NULL),
    -- Kokoprisci | existing export description
    (1642119, 'rinse-france', 'rinse-france-kokoprisci', 'House, breakbeat and bass music selections from the Marseille-born, Paris-based DJ.', NULL),
    -- King Doudou | existing export description
    (1642120, 'rinse-france', 'rinse-france-king-doudou', 'A global rhythm-focused mix exploring rap, reggae and the styles they have spawned through encounters with traditional music.', NULL),
    -- Kiala Ogawa | https://www.rinse.fm/shows/kiala-ogawa
    (1642121, 'rinse-france', 'rinse-france-kiala-ogawa', 'A reflective selection of ambient, jazz, dub, electronic and experimental music in the Maiden Voyage series.', NULL),
    -- Jokkoo Collective | existing export description
    (1642122, 'rinse-france', 'rinse-france-jokkoo-collective', 'Six distinct musical perspectives come together to showcase hybrid Black electronic music and sounds from the diaspora.', NULL),
    -- Machka | existing export description
    (1642123, 'rinse-france', 'rinse-france-machka', 'An exploratory blend of electronic music and instrumental approaches informed by classical training and composition.', NULL),
    -- MABOUL BASMATI | https://www.rinse.fm/shows/maboul-basmati
    (1642124, 'rinse-france', 'rinse-france-maboul-basmati', 'French Vortex is a guest-led music exploration that ranges from vinyl funk, soul and jazz to dub, house, techno and interviews.', NULL),
    -- LU2K | https://www.rinse.fm/episodes/lu2k-13-12-2026-1900
    (1642125, 'rinse-france', 'rinse-france-lu2k', 'Heavy bass-driven electronic sets from a Brooklyn-based DJ and drummer, exploring techno, dubstep, grime and experimental club music.', NULL),
    -- Louise Pétrouchka | https://www.rinse.fm/shows/louise-p%C3%A9trouchka
    (1642126, 'rinse-france', 'rinse-france-louise-petrouchka', 'An inclusive, contemporary dancefloor mix moving through hip-hop, reggaeton, dancehall, Latin sounds and amapiano.', NULL),
    -- Lorkestra | https://www.rinse.fm/shows/lorkestra
    (1642127, 'rinse-france', 'rinse-france-lorkestra', 'Sunny electronic dance selections and guests bring together dancehall, garage, amapiano, Afrobeats and bass music.', NULL),
    -- Lisa More | https://www.rinse.fm/shows/lisa-tsunami
    (1642128, 'rinse-france', 'rinse-france-lisa-more', 'An immersive underground electronic mix navigating electro and breaks, balancing darker depths with more ethereal sounds.', NULL),
    -- LES YEUX FERMÉS | existing export description
    (1642129, 'rinse-france', 'rinse-france-les-yeux-fermes', 'A creative radio listening experience that favors unconventional, hard-to-categorize sonic exploration.', NULL),
    -- Music For Tourist | https://www.rinse.fm/shows/music-for-tourist
    (1642130, 'rinse-france', 'rinse-france-music-for-tourist', 'Summer-flavoured guest selections that range across Latin sounds, jazz, soul, funk, disco and electronic music.', NULL),
    -- Music Casserole | https://kzsu.stanford.edu/schedule/
    (1642131, 'kzsu', 'kzsu-music-casserole', 'A mixed selection of music with no fixed genre stated by the programme.', NULL),
    -- Moonshine | https://www.rinse.fm/shows/moonshine
    (1642132, 'rinse-france', 'rinse-france-moonshine', 'A Montreal party collective showcases global dancefloor sounds including kuduro, amapiano, Afrobeats, dancehall and electronic hybrids.', NULL),
    -- soul street | existing export description
    (1642133, 'kzsu', 'kzsu-soul-street', 'Classic soul music, from danceable boogaloo to quieter ballads.', NULL),
    -- KZSU Time Traveler | existing export description
    (1642135, 'kzsu', 'kzsu-kzsu-time-traveler', 'Indie pop, rock and folk from the mid-2000s onward, with occasional older classics and a segment exploring a particular musical era.', NULL),
    -- Oh Messy Life | https://kzsu.stanford.edu/
    (1642136, 'kzsu', 'kzsu-oh-messy-life', 'Freeform music programming, without a fixed genre or format.', NULL),
    -- The Henry George Program | existing export description
    (1642137, 'kzsu', 'kzsu-the-henry-george-program', 'Interviews and discussions exploring Henry George''s ideas about land economics, poverty, economic efficiency and ethics.', NULL),
    -- Wednesday Night Live | https://kzsu.stanford.edu/wnl/
    (1642139, 'kzsu', 'kzsu-wednesday-night-live', 'Live studio performances and conversations with Bay Area musicians, spanning rock, punk, hip-hop, jazz, country, reggae and experimental music.', 'https://kzsu.stanford.edu/wnl/'),
    -- Stand Up! | existing export description
    (1642140, 'kzsu', 'kzsu-stand-up', 'Protest music and songs about social justice, with egalitarian themes such as workers'' rights, environmentalism, immigrant solidarity and opposition to war.', NULL),
    -- Miley Serious | https://www.rinse.fm/shows/miley-serious
    (1642141, 'rinse-france', 'rinse-france-miley-serious', 'A view of the underground club scene from within, bringing contemporary dance music into contact with industrial and post-punk influences.', NULL),
    -- No One Gets out of these Blues Alive | existing export description
    (1642142, 'kzsu', 'kzsu-no-one-gets-out-of-these-blues-alive', 'An exploration of Delta blues and the music that grew from its traditions.', NULL),
    -- Virtually Happy | https://kzsu.stanford.edu/~red/
    (1642144, 'kzsu', 'kzsu-virtually-happy', 'A playful, free-ranging blend of tunes selected by longtime KZSU DJ Red West.', NULL),
    -- Mixed Up Class | existing export description
    (1642145, 'kzsu', 'kzsu-mixed-up-class', 'European and American classical music, especially choral and vocal works, with local performance information and occasional musical humour.', NULL),
    -- Stuck In A Groove | existing export description
    (1642146, 'kzsu', 'kzsu-stuck-in-a-groove', 'A genre-crossing record selection primarily rooted in jazz, soul and funk, spanning different eras and places.', NULL),
    -- ReJOYce in Jesus presents \"Lift Jesus Higher!\" | existing export description
    (1642147, 'kzsu', 'kzsu-rejoyce-in-jesus-presents-lift-jesus-higher', 'Christian music ranging from gospel praise and worship to hip-hop, reggae and soul, alongside sermons from ReJOYce in Jesus Ministries.', NULL),
    -- Merca Bae | existing export description
    (1642149, 'rinse-france', 'rinse-france-merca-bae', 'Grime, jungle and dubstep meet Latin American and Caribbean rhythms in a bass-centered electronic mix.', NULL),
    -- The Vinyl Frontier | existing export description
    (1642150, 'kzsu', 'kzsu-the-vinyl-frontier', 'Vintage vinyl from KZSU''s record collection, exploring classic rock and roll through familiar hits and lesser-known recordings.', NULL),
    -- The Iron Skillet | existing export description
    (1642152, 'kzsu', 'kzsu-the-iron-skillet', 'Traditional and contemporary country, honky-tonk and bluegrass, with excursions into roots rock and Celtic music.', NULL),
    -- MENTAL HEALTH RADIO par Stencia | existing export description
    (1642153, 'rinse-france', 'rinse-france-mental-health-radio-par-stencia', 'Discussion of mental health and depression, particularly the experiences of racialized and Afro-descendant people and artists.', NULL),
    -- blues with a feelin\' | existing export description
    (1642154, 'kzsu', 'kzsu-blues-with-a-feelin', 'An expressive exploration of blues across generations, artists and styles, from rural traditions to urban blues.', NULL),
    -- Bird Cage | existing export description
    (1642155, 'kzsu', 'kzsu-bird-cage', 'A laid-back Northern California-inspired mix of sun-warmed sounds, including classic soft rock, modern indie and Brazilian bossa nova.', NULL),
    -- The Stacks | existing export description
    (1642156, 'kzsu', 'kzsu-the-stacks', 'Indie music, soul and jazz, balancing older discoveries with new acquisitions.', NULL),
    -- down in the basement | https://www.mixcloud.com/suziboneshaker/
    (1642157, 'kzsu', 'kzsu-down-in-the-basement', 'Post-punk, punk, garage rock, indie, power pop and new wave, mixing new releases with older favourites.', 'https://www.mixcloud.com/suziboneshaker/'),
    -- Menace Progressive | existing export description
    (1642158, 'rinse-france', 'rinse-france-menace-progressive', 'Forward-looking underground club music shaped by the label''s releases and its curated events.', NULL),
    -- Some Songs Without Words | https://kzsu.stanford.edu/
    (1642159, 'kzsu', 'kzsu-some-songs-without-words', 'An exploratory music selection looking for unfamiliar sounds, including music from artists such as Vanishing Twin.', NULL),
    -- Through the Grapevine | existing export description
    (1642160, 'kzsu', 'kzsu-through-the-grapevine', 'Explores the musical influences behind a different artist or album, drawing mainly on indie, classic rock, new wave and pop-rock.', NULL),
    -- Tintinnabulations | https://kzsu.stanford.edu/?source-key=npr.org
    (1642163, 'kzsu', 'kzsu-tintinnabulations', 'Music selections that have included the atmospheric dream pop of Cocteau Twins.', NULL),
    -- I Like to Dance: Shake Off Your Pants | existing export description
    (1642165, 'kzsu', 'kzsu-i-like-to-dance-shake-off-your-pants', 'A high-energy dance mix taking in electronica, funk, Afrobeat, house, trance and dubstep.', NULL),
    -- Paloma Colombe | https://www.rinse.fm/shows/paloma-colombe
    (1642167, 'rinse-france', 'rinse-france-paloma-colombe', 'Adventurous club mixes spanning broken beats, bass and techno, shaped by North African roots and radical queer club culture.', NULL),
    -- Otto Diva | existing export description
    (1642168, 'rinse-france', 'rinse-france-otto-diva', 'A joint radio project from To Van Kao and Le Dom exploring new wave and techno.', NULL),
    -- Olympe4000 | https://www.rinse.fm/shows/olympe4000
    (1642169, 'rinse-france', 'rinse-france-olympe4000', 'Energetic DJ sets and guests moving between techno, electro, breakbeat, trance and bass.', NULL),
    -- Ohjeelo | https://www.rinse.fm/shows/ohjeelo
    (1642170, 'rinse-france', 'rinse-france-ohjeelo', 'A celebration of French Guianese party culture through dancehall, Afrobeat, bass music, jungle, grime and experimental selections.', NULL),
    -- O.Xander | https://www.rinse.fm/shows/o-xander
    (1642171, 'rinse-france', 'rinse-france-o-xander', 'Anime-inspired electronic and ambient selections explore house and occasional pop and R&B alongside Japanese-influenced themes.', NULL),
    -- Rebequita | https://www.rinse.fm/episodes/rebequita-15-12-2026-1800
    (1642174, 'rinse-france', 'rinse-france-rebequita', 'A playful mix of thematic playlists and DJ sets, with selections including reggaeton, soul and jazz.', NULL),
    -- RAAR | https://www.rinse.fm/shows/raar-avec-louisahhh-maelstrom
    (1642175, 'rinse-france', 'rinse-france-raar', 'Punk-minded electronic music from DJs Louisahhh and Maelstrom, bringing together dark electro, gritty techno and post-punk.', NULL),
    -- Queer Cult | https://www.rinse.fm/shows/queer-cult
    (1642176, 'rinse-france', 'rinse-france-queer-cult', 'A queer electronic music showcase featuring guest DJs, house, techno and bass-oriented selections.', NULL),
    -- Public System Recordings | existing export description
    (1642177, 'rinse-france', 'rinse-france-public-system-recordings', 'Independent label showcases musicians and unconventional electronic selections that resist established trends in dance music.', NULL),
    -- SYLVERE | existing export description
    (1642178, 'rinse-france', 'rinse-france-sylvere', 'Techno infused with dancehall and Caribbean sound-system influences.', NULL),
    -- Soyoon | https://www.rinse.fm/shows/soyoon
    (1642179, 'rinse-france', 'rinse-france-soyoon', 'Electronic selections and guest mixes across electro, house, techno, trance, disco and ambient music.', NULL),
    -- ShayBySchai | existing export description
    (1642180, 'rinse-france', 'rinse-france-shaybyschai', 'An Afro-inspired DJ mix with creative selections rooted in the artist''s Guadeloupean heritage.', NULL),
    -- Shampain | https://www.rinse.fm/shows/shampain
    (1642181, 'rinse-france', 'rinse-france-shampain', 'An Irish DJ explores techno, electro and bass, with occasional ambient, experimental and hardcore excursions.', NULL),
    -- Sevenbeatz | https://www.rinse.fm/shows/sevenbeatz
    (1642182, 'rinse-france', 'rinse-france-sevenbeatz', 'High-energy electronic music and guest selections crossing bass, house, trance and dancehall alongside rap and trap.', NULL),
    -- Sébastien Forrester | existing export description
    (1642183, 'rinse-france', 'rinse-france-sebastien-forrester', 'An intimate yet powerful musical journey centered on percussion and the sensibilities of a drummer and composer.', NULL),
    -- Sabor A Mi | existing export description
    (1642184, 'rinse-france', 'rinse-france-sabor-a-mi', 'A versatile mix that connects organic Afro-Latin music with electronic dance sounds.', NULL),
    -- Tysha Cee | https://www.rinse.fm/shows/tysha-cee
    (1642185, 'rinse-france', 'rinse-france-tysha-cee', 'WAH GWAAN explores contemporary Afrobeat and amapiano with hip-hop influences, R&B, soul and guest DJs.', NULL),
    -- To Van Kao | existing export description
    (1642187, 'rinse-france', 'rinse-france-to-van-kao', 'Adventurous electronic club sounds influenced by electro, techno, grime, UK bass and deconstructed club music.', NULL),
    -- Teki Latex | https://www.rinse.fm/shows/teki-latex/
    (1642188, 'rinse-france', 'rinse-france-teki-latex', 'Eclectic underground club sets centered on techno, electro and bass with shifts into grime, broken beats and other styles.', NULL),
    -- Zepequenaï | https://www.rinse.fm/shows/zepequena%C3%AF
    (1642190, 'rinse-france', 'rinse-france-zepequenai', 'A guest-led selection ranging across R&B, jazz, funk, house and more atmospheric music from the Marseille DJ.', NULL),
    -- Young Pulse | existing export description
    (1642191, 'rinse-france', 'rinse-france-young-pulse', 'Vinyl-driven disco and house selections with the sensibilities of a producer and dedicated record collector.', NULL),
    -- Yaël Ohayon | https://www.rinse.fm/shows/ya%C3%ABl-ohayon
    (1642192, 'rinse-france', 'rinse-france-yael-ohayon', 'Dance mixes moving through electro, house, trance, techno, disco and occasional ambient selections.', NULL),
    -- Whitney Weiss | https://www.rinse.fm/shows/whitney-weiss
    (1642193, 'rinse-france', 'rinse-france-whitney-weiss', 'Underground house-oriented DJ mixes informed by years in South American rave culture, often featuring guests and eclectic excursions.', NULL),
    -- WEDOMiEL | existing export description
    (1642194, 'rinse-france', 'rinse-france-wedomiel', 'A music discovery platform focused on emerging artists, particularly those exploring African, Caribbean and other international sounds.', NULL),
    -- Vie Garantie | existing export description
    (1642195, 'rinse-france', 'rinse-france-vie-garantie', 'An avant-garde electronic music curation featuring notable live electronic artists, discoveries and influential sounds.', NULL),
    -- Vanille | https://www.rinse.fm/shows/vanille
    (1642196, 'rinse-france', 'rinse-france-vanille', 'Driving, sharp-edged techno sets with acid house influences and an energetic, unpredictable club sensibility.', NULL),
    -- Technopol | https://www.rinse.fm/shows/technopool
    (1642197, 'rinse-france', 'rinse-france-technopol', 'Conversations about electronic music culture and the industry, covering nightlife, access to DJ careers, labour issues and alternative festival models.', NULL),
    -- Tatie Dee | existing export description
    (1642198, 'rinse-france', 'rinse-france-tatie-dee', 'Dance selections with acid house, garage and dreamy Italo-influenced sounds.', NULL),
    -- RONI | https://www.rinse.fm/shows/roni
    (1642199, 'rinse-france', 'rinse-france-roni', 'Contemporary rave-inspired DJ mixes and guests exploring bass, techno, breakbeat, house and Latin-influenced club sounds.', NULL),
    -- Promesses | https://www.rinse.fm/shows/promesses
    (1642200, 'rinse-france', 'rinse-france-promesses', 'A label and DJ duo explore genre collisions, combining rap, reggaeton, footwork, trance, Jersey club, baile funk, hyperpop and ambient music.', NULL),
    -- Poté | https://www.rinse.fm/shows/pot%C3%A9
    (1642201, 'rinse-france', 'rinse-france-pote', 'Rhythmic music shaped by Saint Lucian roots and experimental, emotive songwriting, with electronic and African influences.', NULL),
    -- POLAAR | https://www.rinse.fm/shows/polaar
    (1642202, 'rinse-france', 'rinse-france-polaar', 'Flore''s label showcases uncompromising underground bass music in its many forms, with a dark, adventurous edge.', NULL),
    -- Naomi | existing export description
    (1642203, 'rinse-france', 'rinse-france-naomi', 'R&B and contemporary hip-hop discovery from a music journalist, foregrounding innovative artists and women in the scene.', NULL),
    -- Mystique | https://www.rinse.fm/shows/mystique
    (1642204, 'rinse-france', 'rinse-france-mystique', 'Rhythm-heavy thematic mixes exploring dancehall, reggaeton, rap and global club styles such as raï and moombahton.', NULL),
    -- MUTEK | https://mutek.org/
    (1642205, 'rinse-france', 'rinse-france-mutek', 'Experimental electronic music and digital creative work associated with Montréal''s MUTEK festival.', 'https://mutek.org/'),
    -- Mattias Mimoun | https://www.rinse.fm/shows/mattias-mimoun-pr%C3%A9sente-croque-monsieur
    (1642206, 'rinse-france', 'rinse-france-mattias-mimoun', 'The Croque-Monsieur series offers jazz and hip-hop alongside experimental music, pop and electronic selections from a pianist and producer.', NULL),
    -- Jim Irie | existing export description
    (1642207, 'rinse-france', 'rinse-france-jim-irie', 'A DJ''s eclectic selection with a foundation in jungle, jazz, soul and house.', NULL),
    -- Jeune à Jamais | existing export description
    (1642208, 'rinse-france', 'rinse-france-jeune-a-jamais', 'Thematic mixes from a label highlighting the younger French rap scene and cross-genre urban music, experimentation and international collaborations.', NULL),
    -- Glitter55 | https://www.rinse.fm/episodes/glitter55-27-02-2023-1600
    (1642209, 'rinse-france', 'rinse-france-glitter55', 'Atāy Time showcases diverse contemporary Arabic electronic music, from Moroccan chaabi and raï influences to forward-looking techno.', NULL),
    -- Giorgi Pipia | existing export description
    (1642210, 'rinse-france', 'rinse-france-giorgi-pipia', 'Experimental sets from a Georgia-based selector.', NULL),
    -- Didi Han | https://www.youtube.com/watch?v=oKwz1xeo0bE | https://www.rinse.fm/episodes/didi-han-22-05-2026-1500
    (1642211, 'rinse-france', 'rinse-france-didi-han', 'An eclectic club mix encompassing acid, house, tribal rhythms, bass and leftfield electronic sounds.', NULL),
    -- Bloodsport | https://www.rinse.fm/shows/bloodsport
    (1642212, 'rinse-france', 'rinse-france-bloodsport', 'Immersive selections combining experimental electronic music and ambient sound.', NULL),
    -- Belaria | existing export description
    (1642213, 'rinse-france', 'rinse-france-belaria', 'An alternative dance mix bringing together Italo disco, electronic body music, synth-pop and new wave.', NULL),
    -- [re]sources | https://www.rinse.fm/shows/resources
    (1642215, 'rinse-france', 'rinse-france-re-sources', 'Tommy Kid''s label presents bass-led DJ selections including dubstep, garage, footwork, jungle, drum and bass and breaks.', NULL),
    -- Neon Cleptu | existing export description
    (1642216, 'lyl', 'lyl-neon-cleptu', 'A subterranean blend of experimental electronic music, psychedelic techno, mystical ambient, IDM, tribal tekno and forward-moving psytrance and Goa trance.', NULL),
    -- 6 Feet Deep | existing export description
    (1642217, 'lyl', 'lyl-6-feet-deep', 'A live-mixed deep dive into rap, with themed explorations of particular regions, eras and aesthetics, connecting old-school, new-school and lesser-known tracks.', NULL),
    -- Des bouquets de fleurs pour ton âme | existing export description
    (1642220, 'lyl', 'lyl-des-bouquets-de-fleurs-pour-ton-ame', 'A tender, reflective sound composition combining intimate field recordings, sweet neo-pop and experimental ambient textures.', NULL),
    -- Double Life | existing export description
    (1642221, 'lyl', 'lyl-double-life', 'A contemplative musical meditation on memory, the past, loss and people left behind.', NULL),
    -- Bienvenue chez Christian Coiffure | existing export description
    (1642222, 'lyl', 'lyl-bienvenue-chez-christian-coiffure', 'A wandering selection alternating between vintage and modern jazz, folk, traditional music and related sounds.', NULL),
    -- Absorbed | existing export description
    (1642224, 'lyl', 'lyl-absorbed', 'Unusual electronic and acoustic sounds reflecting the broad tastes of the Absorb label, with an emphasis on patient listening.', NULL),
    -- Musiques S’en Mêlent | existing export description
    (1642225, 'lyl', 'lyl-musiques-sen-melent', 'A themed exploration of classical music, from Baroque and Impressionism to the avant-garde.', NULL),
    -- Werden | existing export description
    (1642226, 'lyl', 'lyl-werden', 'An international selection of electronic music, experimental sound and field recordings creating a sense of musical disorientation.', NULL),
    -- Tantrique Döner | https://lyl.live/show/tantrique-doner
    (1642227, 'lyl', 'lyl-tantrique-doner', 'An eclectic mix of ambient, chanson, folk, jazz, Brazilian bossa nova and experimental electronic and acoustic selections, presented by Lyon DJ Jean Granon.', NULL),
    -- Transatlantic | existing export description
    (1642228, 'lyl', 'lyl-transatlantic', 'A showcase of music from the Berlin-based Transatlantic label and agency''s roster and wider creative circle, including selections from guest artists.', NULL),
    -- Lime Lodge | existing export description
    (1642229, 'lyl', 'lyl-lime-lodge', 'A textural, experimental sound programme featuring vivid ambient works and guest contributions.', NULL),
    -- L863 FM | https://lyl.live/show/l863
    (1642230, 'lyl', 'lyl-l863-fm', 'DJs from a Rome record shop and its community explore electronic music across ambient, dub, breaks, jungle, noise, gabber and breakcore.', NULL),
    -- inner speaker | existing export description
    (1642231, 'lyl', 'lyl-inner-speaker', 'An ambient and experimental electronic music show exploring sound textures, with guest musical experiments.', NULL),
    -- Ben Bertrand | existing export description
    (1642232, 'lyl', 'lyl-ben-bertrand', 'An hour of ethereal music selected by Brussels-based composer and clarinetist Ben Bertrand.', NULL),
    -- Steep Panning | existing export description
    (1642233, 'lyl', 'lyl-steep-panning', 'A stereo-focused music programme emphasizing timbre, dynamics and unusual panning, inspired by shared listening sessions and discussions.', NULL),
    -- TOCCA IL FUTURO | existing export description
    (1642235, 'lyl', 'lyl-tocca-il-futuro', 'A deep-listening showcase of field recordings, soundtracks, ambient and experimental electronics, including unreleased tracks and focused artist selections.', NULL),
    -- Planète Noire | existing export description
    (1642236, 'lyl', 'lyl-planete-noire', 'A mind-expanding mix of experimental music, narrative soundscapes and trance.', NULL),
    -- ALT + SHIFT | existing export description
    (1642238, 'lyl', 'lyl-alt-shift', 'Trap, cloud rap and contemporary hip-hop selected live from Lyon.', NULL),
    -- BASSES CRÈME | existing export description
    (1642239, 'lyl', 'lyl-basses-creme', 'Rhythm-driven music selections and guest sets from artists, friends and members of Lyon collective HATCH.', NULL),
    -- Spinning Data | existing export description
    (1642241, 'lyl', 'lyl-spinning-data', 'An exploratory selection of archival and contemporary recordings from the margins of recorded music.', NULL),
    -- Funny Disturbed | https://lyl.live/shows/residents?styles=Instrumental
    (1642242, 'lyl', 'lyl-funny-disturbed', 'A haunting, atmospheric instrumental music show with an eerie nocturnal theme.', NULL),
    -- Chapter 1 | existing export description
    (1642243, 'lyl', 'lyl-chapter-1', 'A deep dive into Jamaican reggae and the wider musical culture of Jamaica.', NULL),
    -- 530° | existing export description
    (1642244, 'lyl', 'lyl-530deg', 'A flexible, adventurous sound exploration ranging from experimental listening to more accessible entertainment.', NULL),
    -- Private Sphere | existing export description
    (1642245, 'lyl', 'lyl-private-sphere', 'A reflective sound-selection programme exploring sonic atmospheres and elusive moods through ambient material and musical discoveries.', NULL),
    -- Malice et Fantaisie | existing export description
    (1642246, 'lyl', 'lyl-malice-et-fantaisie', 'A poetic sound journey through ambient, downtempo and loosely structured dub, interspersed with personal narratives, field recordings and spoken word.', NULL),
    -- Herbe à Chat | existing export description
    (1642248, 'lyl', 'lyl-herbe-a-chat', 'A soothing mix of melancholic folk, psychedelic atmospheres, unusual exotica and sound-based relaxation.', NULL),
    -- Quiet Ruins | existing export description
    (1642249, 'lyl', 'lyl-quiet-ruins', 'A genre-crossing sonic exploration from the Silence Collapse collective and label, bringing contrasting musical aesthetics into dialogue.', NULL),
    -- La Discothèque de Superspectives | existing export description
    (1642252, 'lyl', 'lyl-la-discotheque-de-superspectives', 'A crate-digging exploration of contemporary classical and experimental composition, unearthing lesser-known works.', NULL),
    -- Digging Deep | existing export description
    (1642255, 'lyl', 'lyl-digging-deep', 'A gentle, calming blend of folk, modern classical, ambient and new age music.', NULL),
    -- Zchivago’s Disco Dystopia | existing export description
    (1642256, 'lyl', 'lyl-zchivagos-disco-dystopia', 'Underground cassettes and records spanning punk, noise, experimental music and new wave.', NULL),
    -- Double Bubble | existing export description
    (1642257, 'lyl', 'lyl-double-bubble', 'A Japan-based selection of jazz, dub, house, cosmic electronics and varied grooves.', NULL),
    -- The Toscal Tapes | existing export description
    (1642258, 'lyl', 'lyl-the-toscal-tapes', 'A reflective exploration of ambient, new age, experimental and spiritually inflected electronic music.', NULL),
    -- Catalyst | existing export description
    (1642259, 'lyl', 'lyl-catalyst', 'A rough-edged journey from record collections to rave culture, covering techno, electro, wave, EBM, dub and hip-hop.', NULL),
    -- Club Crade | existing export description
    (1642260, 'lyl', 'lyl-club-crade', 'High-energy dance music mixing different styles for the dance floor.', NULL),
    -- The C-Fu\'s Dojo | existing export description
    (1642261, 'lyl', 'lyl-the-c-fu-s-dojo', 'An eclectic, spontaneous vinyl selection of house, techno and their many subgenres.', NULL),
    -- Nghèp | existing export description
    (1642262, 'lyl', 'lyl-nghep', 'A broad exploration of sonic influences, blending gentle melodies, entrancing percussion and vibrant electronics.', NULL),
    -- Echo Pulse | existing export description
    (1642263, 'lyl', 'lyl-echo-pulse', 'A textured journey between gentle atmosphere and aggressive rhythms, drawing on ambient, bass music and trap.', NULL),
    -- Mondo Fluxo | existing export description
    (1642264, 'lyl', 'lyl-mondo-fluxo', 'Tribal electronics, both classic and contemporary dub, experimental sounds and dense sonic landscapes.', NULL),
    -- OBUNTU | existing export description
    (1642265, 'lyl', 'lyl-obuntu', 'An emotionally driven musical exploration linking organic ambient sounds, harsh trap, experimental post-club and bass music with themes of solidarity and community.', NULL),
    -- Windbreak | existing export description
    (1642266, 'lyl', 'lyl-windbreak', 'An exploratory ambient and noise-focused show moving between delicate and abrasive textures, with a narrative approach and international guests.', NULL),
    -- Tasty Love | existing export description
    (1642267, 'lyl', 'lyl-tasty-love', 'A Tokyo-based music selection of R&B, slow jams and new jack swing.', NULL),
    -- Déviances | existing export description
    (1642268, 'lyl', 'lyl-deviances', 'A wandering exploration of contemporary composition, new age, experimental music and vocal works.', NULL),
    -- Les Sinueuses | existing export description
    (1642269, 'lyl', 'lyl-les-sinueuses', 'An emotionally intense, eclectic sound world ranging from gentle ambient textures to rich, aggressive and danceable techno.', NULL),
    -- Recall | existing export description
    (1642270, 'lyl', 'lyl-recall', 'Electronic music from the 1990s and early 2000s, exploring the storytelling and uplifting energy of rave culture.', NULL),
    -- Bœuf et Brocoli | existing export description
    (1642271, 'lyl', 'lyl-boeuf-et-brocoli', 'An informal, free-form conversation and music show built around personal reflections, musical references and new discoveries.', NULL),
    -- Temple Of Faitiche | existing export description
    (1642272, 'lyl', 'lyl-temple-of-faitiche', 'An eclectic sound exploration curated by Faitiche label artists, covering archival anthropological material, experimental composition and different electronic styles.', NULL),
    -- L\'anabase | existing export description
    (1642273, 'lyl', 'lyl-l-anabase', 'A sonic narrative exploring displacement and connections between Greece and Palestine through an audiovisual research project.', NULL),
    -- (x)=musik | existing export description
    (1642274, 'lyl', 'lyl-x-musik', 'A conceptual music programme treating musical sound as an independent variable, with an open-ended listening approach.', NULL),
    -- Nuances | existing export description
    (1642275, 'lyl', 'lyl-nuances', 'A poetic, introspective exploration of personal experiences and intimate emotional nuances.', NULL),
    -- Digging A Big Hole | existing export description
    (1642276, 'lyl', 'lyl-digging-a-big-hole', 'An exploration of Poland''s underground music scene alongside selections by associated artists and influences from around the world.', NULL),
    -- Horny Music for Ambient People | existing export description
    (1642277, 'lyl', 'lyl-horny-music-for-ambient-people', 'Slow, immersive ambient music emphasizing texture, sensuality and subtle shifts in sound.', NULL),
    -- instinctive travel | existing export description
    (1642278, 'lyl', 'lyl-instinctive-travel', 'A journey balancing danceable beats with introspective soundscapes.', NULL),
    -- I don’t remember being less real | existing export description
    (1642279, 'lyl', 'lyl-i-dont-remember-being-less-real', 'An independent, DIY music selection drawing on cassette culture, reggae and experimental music.', NULL),
    -- FROM NOWON | existing export description
    (1642280, 'lyl', 'lyl-from-nowon', 'A floating, uplifting sound selection with a flowing and timeless sensibility.', NULL),
    -- Sudden Afternoon | existing export description
    (1642281, 'lyl', 'lyl-sudden-afternoon', 'Adventurous electronic music blending twisted dub, hard-edged tracks and experimental excursions.', NULL),
    -- LEAlitäten | existing export description
    (1642282, 'rdl', 'rdl-lealitaten', 'Former staff of Freiburg''s initial reception centre for refugees discuss working conditions, staffing pressures and their effects on refugees, offering first-hand perspectives critical of sensational media coverage.', NULL),
    -- Musikmagazin | existing export description
    (1642283, 'rdl', 'rdl-musikmagazin', 'A German-language music magazine with concert news, artist interviews, new releases and music across a range of genres.', NULL),
    -- Die Hörspieltruhe | existing export description
    (1642284, 'rdl', 'rdl-die-horspieltruhe', 'An exploration of radio drama by a Freiburg audio theatre collective, introducing plays and offering insight into the process of writing, voicing, directing and producing them.', NULL),
    -- \'VielFalter\' - Magazin für Polyphonie und Selbstbestimmung | existing export description
    (1642285, 'rdl', 'rdl-vielfalter-magazin-fur-polyphonie-und-selbstbestimmung', 'A magazine rooted in criticism of psychiatric institutions, now exploring a wider range of issues concerned with diversity, personal autonomy and making space for different voices.', NULL),
    -- KlassenJustizInSüdbaden - KJiS | existing export description
    (1642286, 'rdl', 'rdl-klassenjustizinsudbaden-kjis', 'A critical look at the justice system in southern Baden, focusing on how poverty, class, precarious work and refugee status affect access to legal protection and fair treatment.', NULL),
    -- Onda-Info | https://www.npla.de/redaktion/onda-info/
    (1642287, 'rdl', 'rdl-onda-info', 'A magazine of reporting and audio features on Latin America, from Indigenous rights and gender-based violence to queer music scenes and ecotourism, informed by local correspondents.', 'https://www.npla.de/redaktion/onda-info/'),
    -- Ausbruch - Die Antirepressionswelle | existing export description
    (1642288, 'rdl', 'rdl-ausbruch-die-antirepressionswelle', 'News and features examining repression and political activism, with an emphasis on the experiences and concerns of activist movements.', NULL),
    -- Chaosradio Freiburg | https://rdl.de/person/orbit; https://rdl.de/beitrag/chaosradio-freiburg-0x2c
    (1642289, 'rdl', 'rdl-chaosradio-freiburg', 'A participatory programme from Freiburg''s Chaos Computer Club, mixing music and discussion of digital technology, hacking culture and current issues in the digital world.', NULL),
    -- Fokus Südwest | existing export description
    (1642290, 'rdl', 'rdl-fokus-sudwest', 'Regional current affairs and reporting from Baden-Württemberg and neighbouring areas of France and Switzerland.', NULL),
    -- Focus International | https://rdl.de/sendung/focus-international
    (1642291, 'rdl', 'rdl-focus-international', 'International current affairs, with reporting and interviews examining political developments, elections and their wider social context, including coverage of Latin America.', NULL),
    -- Historisches Tagesinfo | existing export description
    (1642292, 'rdl', 'rdl-historisches-tagesinfo', 'Archival broadcasts from Radio Dreyeckland''s former daily news magazine, offering a historical perspective on local and political events through the station''s original reporting.', NULL),
    -- Infomagazin | existing export description
    (1642293, 'rdl', 'rdl-infomagazin', 'A selection of current reports exploring political and social issues in Freiburg and around the world.', NULL),
    -- O-Ton Playback | existing export description
    (1642294, 'rdl', 'rdl-o-ton-playback', 'Extended, minimally edited recordings of live events and readings, with occasional produced audio features.', NULL),
    -- Roman Flügel | existing export description
    (1642836, 'rinse', 'rinse-roman-flugel', 'Deep, progressive house and techno mixes from the German DJ and producer.', NULL),
    -- Tomás Urquieta | https://www.rinse.fm/shows/tom%C3%A1s-urquieta
    (1642951, 'rinse-france', 'rinse-france-tomas-urquieta', 'A showcase of underground electronic artists and scenes from across the world, with mixes rooted in house and techno.', NULL),
    -- Banoffee Pies with DJ Autumn | existing export description
    (1642981, 'swu', 'swu-banoffee-pies-with-dj-autumn', 'Hybrid club music and post-dubstep explorations from the Banoffee Pies label, with DJ Autumn and guest mixes.', NULL),
    -- Axle | existing export description
    (1642982, 'swu', 'swu-axle', 'Dubstep, dark garage and grime drawing on the early-2000s underground sound.', NULL),
    -- Alexisitry | existing export description
    (1642983, 'swu', 'swu-alexisitry', 'Fast, high-energy techno and electronic music showcasing local and international producers alongside the host’s own work.', NULL),
    -- Addison Groove | existing export description
    (1642984, 'swu', 'swu-addison-groove', 'A varied electronic dance music journey through dub, techno and jungle.', NULL),
    -- Aæe | existing export description
    (1642985, 'swu', 'swu-aaee', 'Music from Brazil, Latin America and elsewhere, including the host’s new and unreleased tracks.', NULL),
    -- A Sagittariun | existing export description
    (1642986, 'swu', 'swu-a-sagittariun', 'Driving club techno followed by deeper, more experimental electronic selections, blending new releases with older records.', NULL),
    -- A For Alpha | https://www.rinse.fm/shows/a-for-alpha
    (1642987, 'swu', 'swu-a-for-alpha', 'Energetic underground house, techno and garage from the early 1990s to today, including guest mixes and record-shop finds.', NULL),
    -- Born On Road | https://www.rinse.fm/episodes/born-on-road-15-02-2024-2100
    (1642988, 'swu', 'swu-born-on-road', 'Drum-and-bass and jungle from the Born On Road crew, with new releases, guest appearances and lively conversation.', NULL),
    -- Boogie Cafe | existing export description
    (1642989, 'swu', 'swu-boogie-cafe', 'Jazz-influenced electronic music spanning house, nu-jazz and broken beat.', NULL),
    -- Blacksmith & Frenic | existing export description
    (1642990, 'swu', 'swu-blacksmith-frenic', 'Hip-hop, rap and soul, with artist interviews and producer showcases.', NULL),
    -- Ben Daley | existing export description
    (1642991, 'swu', 'swu-ben-daley', 'UK and US house and garage spanning three decades of record collecting.', NULL),
    -- Dave Harvey | https://www.rinse.fm/episodes/dave-harvey-05-12-2023-1900
    (1642992, 'swu', 'swu-dave-harvey', 'Dancefloor-oriented music spanning house, breakbeat and techno.', NULL),
    -- Dani Whylie | existing export description
    (1642993, 'swu', 'swu-dani-whylie', 'Forward-thinking techno, house, electro and related electronic sounds.', NULL),
    -- Dan Kelly | existing export description
    (1642994, 'swu', 'swu-dan-kelly', 'Eclectic bass-heavy dance music across genres and tempos.', NULL),
    -- Daffy | existing export description
    (1642995, 'swu', 'swu-daffy', 'UK garage, including four-to-the-floor, speed garage and two-step, alongside breakbeat.', NULL),
    -- Club Djembe | existing export description
    (1642996, 'swu', 'swu-club-djembe', 'Bristol-based dance music selections rooted in UK funky, amapiano and Afro house.', NULL),
    -- Feel The Real | existing export description
    (1642997, 'swu', 'swu-feel-the-real', 'Rare groove, boogie, 1980s soul and house alongside humorous everyday conversation.', NULL),
    -- Emmet Read | https://www.rinse.fm/shows/emmet-read
    (1642998, 'swu', 'swu-emmet-read', 'Playful Italo disco, disco and house DJ sets with a retro-modern club sound.', NULL),
    -- Dual Monitor | existing export description
    (1642999, 'swu', 'swu-dual-monitor', 'High-energy electronic mixes blending bass music, broken rhythms and genre-crossing club sounds.', NULL),
    -- Don\'t Admit Defeat | existing export description
    (1643000, 'swu', 'swu-don-t-admit-defeat', 'Upbeat house and related dance music with an energetic, lighthearted attitude.', NULL),
    -- Hardcore Energy | existing export description
    (1643001, 'swu', 'swu-hardcore-energy', 'Modern hardcore, jungle and techno alongside early hardcore and rave classics.', NULL),
    -- Gemmy | existing export description
    (1643002, 'swu', 'swu-gemmy', 'New and classic dubstep, grime, UK garage and hip-hop, plus discussion of Bristol’s underground music scene.', NULL),
    -- Gardna | https://www.rinse.fm/episodes/gardna-08-10-2026-1600
    (1643003, 'swu', 'swu-gardna', 'Soundsystem-oriented sets spanning drum-and-bass, reggae, house, garage and other dance music.', NULL),
    -- Foundation Audio with Chad Dubz | existing export description
    (1643004, 'swu', 'swu-foundation-audio-with-chad-dubz', 'Dubstep, dub-influenced sounds, grime and industrial underground bass music, including the host''s latest productions.', NULL),
    -- Firenze Phoenix | existing export description
    (1643005, 'swu', 'swu-firenze-phoenix', 'Contemporary rap and R&B discoveries.', NULL),
    -- Jakes | existing export description
    (1643006, 'swu', 'swu-jakes', 'Classic and cutting-edge 140 BPM dubstep from the Hench Recordings label.', NULL),
    -- IZIEIN | existing export description
    (1643007, 'swu', 'swu-iziein', 'Genre-crossing bass-driven electronic music, combining R&B, future beats, soul and hip-hop with UK funky, amapiano, house and grime.', NULL),
    -- Ishmael Ensemble | existing export description
    (1643008, 'swu', 'swu-ishmael-ensemble', 'Conversations with jazz and alternative electronic musicians about their creative processes and musical influences.', NULL),
    -- Ishan Sound | existing export description
    (1643009, 'swu', 'swu-ishan-sound', 'Dub, 140 BPM bass music, jungle and rave, featuring exclusive tracks and international guest mixes.', NULL),
    -- Intrigue with Ben Soundscape | existing export description
    (1643010, 'swu', 'swu-intrigue-with-ben-soundscape', 'Deep, rolling drum-and-bass with classic tracks and unreleased dubs.', NULL),
    -- Inner Echo | existing export description
    (1643011, 'swu', 'swu-inner-echo', 'A broad selection of bass-focused music, including new tracks from Inner Echo and EchoPlex Records.', NULL),
    -- Hypershé | existing export description
    (1643012, 'swu', 'swu-hypershe', 'Fast, energetic hardcore, jungle, 160 BPM music and techno.', NULL),
    -- Hodge | https://www.rinse.fm/episodes/hodge-06-11-2026-2100
    (1643013, 'swu', 'swu-hodge', 'Techno DJ mixes.', NULL),
    -- Hijinx | existing export description
    (1643014, 'swu', 'swu-hijinx', 'Bass music explorations across tempos from 110 to 170 BPM.', NULL),
    -- Laid Blak with DJ Bunjy & MC Joe Peng | https://www.rinse.fm/episodes/laid-blak-with-dj-bunjy-mc-joe-peng-19-10-2026-1400
    (1643015, 'swu', 'swu-laid-blak-with-dj-bunjy-mc-joe-peng', 'Drum-and-bass, jungle and reggae with guest appearances, conversation and a mix of contemporary and older musical influences.', NULL),
    -- Kyrist | existing export description
    (1643016, 'swu', 'swu-kyrist', 'Dark, bass-heavy electronic DJ sets delivered with a soulful touch.', NULL),
    -- Keeno | existing export description
    (1643017, 'swu', 'swu-keeno', 'Orchestral and melodic drum-and-bass, featuring productions from the host’s Keeno Music label.', NULL),
    -- Kaotik Kartel | existing export description
    (1643018, 'swu', 'swu-kaotik-kartel', 'Fresh reggae, dancehall and jungle selections from the Kaotik Kartel crew.', NULL),
    -- K-65 | https://www.rinse.fm/episodes/k-65-23-04-2025-2200
    (1643019, 'swu', 'swu-k-65', 'Electro, breakbeat and techno DJ mixes, usually paired with a guest mix from an emerging DJ or producer.', NULL),
    -- Jurango | existing export description
    (1643020, 'swu', 'swu-jurango', 'Hypnotic, adventurous electronic music spanning underground bass, techno and international club sounds.', NULL),
    -- Josi Devil | existing export description
    (1643021, 'swu', 'swu-josi-devil', 'Experimental club and bass music, including guest mixes that explore less familiar styles.', NULL),
    -- More Soup DJs | https://www.rinse.fm/shows/more-soup-djs
    (1643022, 'swu', 'swu-more-soup-djs', 'A warm, groove-led vinyl selection of jazz, funk, Afrobeat, Latin soul, Brazilian disco, salsa, boogie and roots music.', NULL),
    -- Mistafire | existing export description
    (1643023, 'swu', 'swu-mistafire', 'Global underground hip-hop and lyric-driven 140 BPM music, with interviews and live performances from Bristol and beyond.', NULL),
    -- Milly on Air | existing export description
    (1643024, 'swu', 'swu-milly-on-air', 'Playful, bass-heavy dance music moving across genres, with euphoric, psychedelic and cosmic textures.', NULL),
    -- Millicent | https://www.rinse.fm/episodes/millicent-12-01-2026-1800 | https://www.rinse.fm/episodes/millicent-09-02-2026-1800
    (1643025, 'swu', 'swu-millicent', 'Broken beat, dubstep, techno, grime and other Bristol-connected sounds, building from slower selections towards dancefloor tempos.', NULL),
    -- Medis | https://www.rinse.fm/shows/medis
    (1643026, 'swu', 'swu-medis', 'Experimental UK underground club music encompassing dubstep, grime, trap and hip-hop.', NULL),
    -- MAMBA | existing export description
    (1643027, 'swu', 'swu-mamba', 'Soundsystem-inspired mixes of dubstep, jungle, breakbeat and garage.', NULL),
    -- Longeez | https://www.rinse.fm/episodes/longeez-17-12-2026-2300
    (1643028, 'swu', 'swu-longeez', 'Intense, unpredictable underground dance music ranging from techno to drum-and-bass, jungle and breakbeat.', NULL),
    -- Palm Way View | existing export description
    (1643029, 'swu', 'swu-palm-way-view', 'Eclectic cutting-edge electronic selections from techno and electro to ambient, dub and jungle.', NULL),
    -- OPR8 | existing export description
    (1643030, 'swu', 'swu-opr8', 'Wide-ranging electronic music from atmospheric ambient to hard-hitting jungle, mixing current productions and classics.', NULL),
    -- No Nation | existing export description
    (1643032, 'swu', 'swu-no-nation', 'Introspective, melodic electronic selections combining expressive drum breaks with melancholy and emotionally contrasting moods.', NULL),
    -- Roo | https://www.rinse.fm/episodes/roo-11-12-2026-1200-2
    (1643033, 'swu', 'swu-roo', 'Deep, soulful house and broken beat selections from the DJ’s record collection.', NULL),
    -- Roaming Data | existing export description
    (1643034, 'swu', 'swu-roaming-data', 'Dance music between 125 and 145 BPM, ranging from atmospheric house to techy breakbeat.', NULL),
    -- Pinch | https://www.rinse.fm/episodes/pinch-14-03-2024-2100
    (1643037, 'swu', 'swu-pinch', 'Dubstep, grime, techno and experimental bass music, with exclusive and forthcoming tracks selected by Tectonic label founder Pinch.', NULL),
    -- PHIA500 | https://www.mixcloud.com/SelectorRadio/after-dark-w-phia500-worlseyy-manix-cool-hand-flex-9-may-2025/
    (1643038, 'swu', 'swu-phia500', 'High-energy old-school dance sounds, including early UK garage, jungle and hardcore.', NULL),
    -- Peter Storm | existing export description
    (1643039, 'swu', 'swu-peter-storm', 'Soulful house and neo-soul selections that explore the relationship between the two genres.', NULL),
    -- See No Evil | https://www.rinse.fm/episodes/see-no-evil-13-12-2026-1400
    (1643040, 'swu', 'swu-see-no-evil', 'Dance music spanning amapiano, house and UK funky, with occasional interviews and live MC performances.', NULL),
    -- Samba, Glume and Phossa | existing export description
    (1643043, 'swu', 'swu-samba-glume-and-phossa', 'Bass-heavy mixes between 100 and 170 BPM, ranging from amapiano to breakbeat with an emphasis on 130–140 BPM sounds and guest DJs.', NULL),
    -- Safiye | https://www.rinse.fm/episodes/safiye-10-03-2026-1400
    (1643044, 'swu', 'swu-safiye', 'Mood-led electronic selections including house and other dance music, with guest mixes.', NULL),
    -- Saaaz | existing export description
    (1643045, 'swu', 'swu-saaaz', 'Underground and emerging beat-makers, spanning soul-hop, phonk, lo-fi and drum-and-bass.', NULL),
    -- Ruth Royall & Euphonique | https://www.rinse.fm/episodes/ruth-royall-aph-euphonique-20-02-2026-1600
    (1643046, 'swu', 'swu-ruth-royall-euphonique', 'Underground dance music from the UK and beyond, including drum-and-bass, breakbeat and garage.', NULL),
    -- Rukus & A:sine | https://www.rinse.fm/shows/rukus-asine | https://full-fat.uk/
    (1643047, 'swu', 'swu-rukus-a-sine', 'UK underground electronic music from the Full Fat label’s DJs, with bass music, garage, breakbeat and guest mixes.', 'https://full-fat.uk/'),
    -- Ruggz | existing export description
    (1643048, 'swu', 'swu-ruggz', 'Contemporary Latin bass and baile funk alongside related club music.', NULL),
    -- Ruffneck Ting with Dazee | existing export description
    (1643049, 'swu', 'swu-ruffneck-ting-with-dazee', 'Jungle dancefloor selections from the longstanding Bristol label Ruffneck Ting.', NULL),
    -- Sufferah\'s Choice with Stryda | existing export description
    (1643050, 'swu', 'swu-sufferah-s-choice-with-stryda', 'Roots reggae and dub selections with Dubkasm’s Stryda.', NULL),
    -- Steve Rice | existing export description
    (1643051, 'swu', 'swu-steve-rice', 'Reggae, soul, jazz and R&B from the 1960s and 1970s, with personal stories and commentary on the music''s history.', NULL),
    -- Spiney | existing export description
    (1643052, 'swu', 'swu-spiney', 'UK house music selected for the dancefloor.', NULL),
    -- SPICYIVY | existing export description
    (1643053, 'swu', 'swu-spicyivy', 'Feel-good disco classics and house edits, with special guest DJs.', NULL),
    -- Spectral | existing export description
    (1643054, 'swu', 'swu-spectral', 'Bass music across a variety of tempos, with exclusive dubplates and guest mixes.', NULL),
    -- Sophia Loizou | existing export description
    (1643055, 'swu', 'swu-sophia-loizou', 'Futuristic experimental electronic and soundsystem music, with extreme sound design and imaginative, unfamiliar soundworlds.', NULL),
    -- Sofa Sound Bristol | existing export description
    (1643056, 'swu', 'swu-sofa-sound-bristol', 'A drum-and-bass showcase connected to DLR''s Bristol-based Sofa Sound label.', NULL),
    -- TOYS Berlin | https://www.rinse.fm/episodes/toys-berlin-12-12-2026-2300
    (1643057, 'swu', 'swu-toys-berlin', 'House, garage and bass music with guest DJ sets from a Berlin queer fundraiser party collective and record label.', NULL),
    -- Toby Ross | existing export description
    (1643058, 'swu', 'swu-toby-ross', 'Jungle, hardcore and breakbeat selections for rave and dancefloor listening.', NULL),
    -- ZamZam Sounds | existing export description
    (1643061, 'swu', 'swu-zamzam-sounds', 'Dub-oriented music rooted in soundsystem culture, with sets from E3 and Tracy followed by guest mixes.', NULL),
    -- Yusuf Suave | existing export description
    (1643062, 'swu', 'swu-yusuf-suave', 'A blend of contemporary UK club music and selections inspired by warmer regions.', NULL),
    -- Yuseemi | existing export description
    (1643063, 'swu', 'swu-yuseemi', 'Dancehall, amapiano and related global club music, spotlighting both popular and underground tracks.', NULL),
    -- Young Lion | existing export description
    (1643064, 'swu', 'swu-young-lion', 'Conscious roots reggae, dub and steppas with a positive message and heavyweight bass.', NULL),
    -- YOSH | existing export description
    (1643065, 'swu', 'swu-yosh', 'Underground breakbeat and two-step garage selections.', NULL),
    -- Yanari | existing export description
    (1643066, 'swu', 'swu-yanari', 'Percussive and melodic electronic music across varying tempos, including new releases, classics and exclusive productions from the DJ.', NULL),
    -- Worm Disco Club | existing export description
    (1643067, 'swu', 'swu-worm-disco-club', 'Eclectic groove-focused mixes combining jazz, Latin, Brazilian and Caribbean music.', NULL),
    -- Viridity | existing export description
    (1643069, 'swu', 'swu-viridity', 'Curated drum-and-bass sets showcasing Bristol’s scene through original productions and guest mixes.', NULL),
    -- Universal Magnetic | https://www.rinse.fm/episodes/universal-magnetic-26-11-2026-1400
    (1643070, 'swu', 'swu-universal-magnetic', 'Soulful, rhythmic jazz, house and broken beat selections.', NULL),
    -- TRUTH | existing export description
    (1643071, 'swu', 'swu-truth', 'Deep, dark and bass-heavy dubstep from New Zealand’s TRUTH.', NULL),
    -- Swankout | existing export description
    (1643072, 'swu', 'swu-swankout', 'Rave, breakbeat and bass-driven electronic dance music.', NULL),
    -- Surgeons Girl | existing export description
    (1643073, 'swu', 'swu-surgeons-girl', 'Electronic music ranging from ambient to techno, including improvisations using hardware instruments.', NULL),
    -- Sir Hiss | existing export description
    (1643074, 'swu', 'swu-sir-hiss', '140 BPM club music blending grime, electro, dark garage and UK funky.', NULL),
    -- Rose Holland | https://www.rinse.fm/episodes/rose-holland-02-10-2026-1800-2
    (1643075, 'swu', 'swu-rose-holland', 'Genre-crossing electronic, soul, bass and dubstep selections, including previews of Rose Holland''s unreleased productions.', NULL),
    -- Room Service with Gallegos | https://www.rinse.fm/episodes/room-service-with-gallegos-05-05-2025-1900-2
    (1643076, 'swu', 'swu-room-service-with-gallegos', 'Vinyl-led DJ selections and exclusive guest mixes, including house, techno and hip-hop.', NULL),
    -- PBR Streetgang | https://www.rinse.fm/episodes/pbr-streetgang-15-12-2026-1600
    (1643077, 'swu', 'swu-pbr-streetgang', 'Eclectic house, disco and other dance music selections, with fresh releases, rarities and guests from around the world.', NULL),
    -- Party Response with ARLO | https://www.rinse.fm/episodes/party-response-with-arlo-21-10-2026-1600
    (1643078, 'swu', 'swu-party-response-with-arlo', 'Energetic Bristol dancefloor music, including house, techno and garage.', NULL),
    -- Mystic State | existing export description
    (1643079, 'swu', 'swu-mystic-state', 'Drum-and-bass and related electronic music with DJs Mike and Will.', NULL),
    -- Lily Huu | existing export description
    (1643080, 'swu', 'swu-lily-huu', 'A range of electronic music emphasizing Bristol and UK bass sounds, including unreleased tracks.', NULL),
    -- LEXXI | existing export description
    (1643081, 'swu', 'swu-lexxi', 'An eclectic blend of R&B, dancehall, electronica and global club music.', NULL),
    -- Jay0117 & Stulla | https://www.rinse.fm/episodes/jay0117-stulla-13-11-2023-1700
    (1643082, 'swu', 'swu-jay0117-stulla', 'A conversational show mixing guest interviews from Bristol’s music scene with new and old tracks, particularly grime and rap.', NULL),
    -- Headset with Skillis | https://www.rinse.fm/episodes/headset-with-skillis-11-12-2026-2100
    (1643083, 'swu', 'swu-headset-with-skillis', 'Scottish underground club music from Headset’s Skillis, spanning bass music, dubstep, techno, house and garage.', NULL),
    -- Finlay Shakespeare | existing export description
    (1643084, 'swu', 'swu-finlay-shakespeare', 'Leftfield and experimental electronic music from around the world.', NULL),
    -- Felix Joy | https://www.rinse.fm/shows/felix-joy | https://www.rinse.fm/channels/swu
    (1643085, 'swu', 'swu-felix-joy', 'An eclectic breakfast programme mixing dance music, disco, house and R&B with unreleased tracks, special selections and guest interviews.', NULL),
    -- DJ Die presents GutterFunk | https://www.rinse.fm/shows/dj-die-presents-gutterfunk
    (1643086, 'swu', 'swu-dj-die-presents-gutterfunk', 'Genre-crossing electronic dance music from Bristol''s GutterFunk label, including drum-and-bass, jungle and funk.', NULL),
    -- Distance | existing export description
    (1643087, 'swu', 'swu-distance', 'Darker dubstep selections, including forthcoming Chestplate label material and commentary on favourite tracks.', NULL),
    -- Circumference | existing export description
    (1643088, 'swu', 'swu-circumference', 'Alternative electronic music spanning drum-and-bass, dubstep, 140 BPM bass music, garage and electronica.', NULL),
    -- Chloe Sage | existing export description
    (1643089, 'swu', 'swu-chloe-sage', 'UK rap, drill, trap, West Coast hip-hop and R&B.', NULL),
    -- Bell Curve | existing export description
    (1643090, 'swu', 'swu-bell-curve', 'High-energy, forward-thinking bass music and dancefloor selections.', NULL),
    -- Bedroom Rat Records | existing export description
    (1643091, 'swu', 'swu-bedroom-rat-records', 'UK garage classics and contemporary releases from Bedroom Rat Records, with guest DJs and a nostalgic club sound.', NULL),
    -- 0079 | https://www.rinse.fm/episodes/0079-25-03-2024-2300
    (1643092, 'swu', 'swu-0079', 'Original electronic productions and recent favourites including exclusive Bristol tracks, dubstep and drum-and-bass.', NULL),
    -- North American Music Exchange | https://radio.cfrc.ca/programs
    (1643480, 'cfrc', 'cfrc-north-american-music-exchange', 'A musical exchange between Canadian and American perspectives, exploring folk, rock, blues and alternative music with an educational approach to discovery.', NULL),
    -- 613 Underground | existing export description
    (1643505, 'cfrc', 'cfrc-613-underground', 'A spotlight on underground culture and sounds outside the mainstream.', NULL),
    -- CFRU Live Broadcasts | existing export description
    (1643782, 'cfru', 'cfru-cfru-live-broadcasts', 'Live coverage and radio programming from events in and around Guelph.', NULL),
    -- Emerald | existing export description
    (1644279, 'rinse', 'rinse-emerald', 'Precious Stones Radio highlights the label''s latest releases and discoveries alongside club favorites through both vinyl and digital DJ selections.', NULL),
    -- Fold | existing export description
    (1644284, 'rinse', 'rinse-fold', 'A record digger''s eclectic electronic music selection, bringing together rare older, current and upcoming tracks.', NULL),
    -- JAEL | existing export description
    (1644291, 'rinse', 'rinse-jael', 'A mix of exclusive new electronic tracks from bass, garage, 140 BPM and jungle scenes.', NULL),
    -- Maxye | existing export description
    (1649237, 'rinse-france', 'rinse-france-maxye', 'Groovy house, disco and global music with influences from dance scenes in Chicago, Lagos and Berlin.', NULL),
    -- Mike Shawe | https://www.rinse.fm/episodes/mike-shawe-20-05-2025-1200 | https://linktr.ee/mikeshawe
    (1649292, 'swu', 'swu-mike-shawe', 'Rare and deep-grooving disco, soul, funk, boogie and house records.', 'https://linktr.ee/mikeshawe'),
    -- overheard | existing export description
    (1649868, 'kzsu', 'kzsu-overheard', 'Each episode builds a music selection around a song currently popular with Stanford students, from mainstream chart hits to rediscovered favourites or campus-specific trends.', NULL),
    -- Night Service | existing export description
    (1650392, 'rinse', 'rinse-night-service', 'Co-founders Bailey Ibbs and Paige and international guests play groovy, dancefloor-driven techno.', NULL),
    -- La Radio | existing export description
    (1651267, 'rdl', 'rdl-la-radio', 'Queer and feminist community radio covering varied social, cultural and political topics, centring the voices and perspectives of women, lesbians, intersex, nonbinary and trans people.', NULL),
    -- Sound Wheels | https://sound-animal.com/music-love-blog/blog/7290447/sound-animal-interviews-r-duck; https://podcasts.apple.com/us/podcast/the-r-duck-show/id1339350829
    (1655295, 'kzsu', 'kzsu-sound-wheels', 'Adventurous experimental and ambient music, with electronic textures, improvised sounds, live performances and commentary from the host and guests.', 'https://podcasts.apple.com/us/podcast/the-r-duck-show/id1339350829'),
    -- light&shadows | existing export description
    (1658119, 'kzsu', 'kzsu-light-shadows', 'An eclectic selection from a personal record collection and playlists, centring music of the Global South alongside European and North American favourites.', NULL),
    -- Sonic Mood Ring | https://wmbr.org/cgi-bin/show?id=7199
    (1659028, 'wmbr', 'wmbr-sonic-mood-ring', 'Mood-driven music and unusual sounds across indie rock, international pop, blues, oldies, bird calls and space-related recordings.', NULL),
    -- Bike Talk | https://wmbr.org/cgi-bin/show?eid=37435
    (1659029, 'wmbr', 'wmbr-bike-talk', 'An open, community-oriented discussion about cycling, including advice, advocacy, history, current issues and biking events.', NULL),
    -- Phone Scam | https://kzsulive.stanford.edu/schedule/
    (1659533, 'kzsu', 'kzsu-phone-scam', 'A genre-spanning personal music selection organised around emotional moods and the DJ''s current musical fascinations.', NULL),
    -- Stop Making Sense | existing export description
    (1659534, 'kzsu', 'kzsu-stop-making-sense', 'Funky, head-nodding grooves across musical genres and decades, with a playful attitude.', NULL),
    -- Tea Party | https://kzsulive.stanford.edu/schedule/
    (1660952, 'kzsu', 'kzsu-tea-party', 'A wide-ranging music mix without a fixed style.', NULL),
    -- Laniakea | existing export description
    (1660985, 'lyl', 'lyl-laniakea', 'A selection of contemporary electronic music curated by Silvia of the Lente Fantasma and Yerevan Tapes labels.', NULL),
    -- Ilian Tape | existing export description
    (1661635, 'rinse', 'rinse-ilian-tape', 'The Zenker Brothers present the label''s adventurous selections ranging from breakbeats, techno and drum and bass to ambient and house.', NULL),
    -- Urzica 3000 | existing export description
    (1662407, 'lyl', 'lyl-urzica-3000', 'An emotionally attuned electronic music programme from Bucharest DJ and producer Admina, rooted in queer and experimental club culture.', NULL),
    -- dreampage | existing export description
    (1662409, 'lyl', 'lyl-dreampage', 'An intimate, esoteric listening experience curated by Violeta de Mira.', NULL),
    -- FORGIVE YOURSELF | existing export description
    (1662410, 'lyl', 'lyl-forgive-yourself', 'Contemporary post-punk, darkwave and experimental electronic music, selected by Tout Debord and guests.', NULL),
    -- Money Power Land Solidarity | existing export description
    (1663713, 'kfai', 'kfai-money-power-land-solidarity', 'A weekly talk programme spotlighting working-class movements and organizing in Minnesota.', NULL),
    -- gourmet pasta recipes | existing export description
    (1663833, 'lyl', 'lyl-gourmet-pasta-recipes', 'An eclectic and playful music mix emphasizing adventurous selections, experimental sounds and stylistic surprises.', NULL),
    -- SON’A SOUND CLUB | existing export description
    (1663834, 'lyl', 'lyl-sona-sound-club', 'A bass music journey connecting sound system culture and contemporary production, spotlighting Afro-diasporic musical heritage, deep bass and old-school influences.', NULL),
    -- Overnight Music | https://wwoz.org/programs/overnight-music-monday; https://wwoz.org/programs/overnight-music-thursday
    (1663921, 'wwoz', 'wwoz-overnight-music', 'Overnight music programming featuring contemporary jazz.', NULL),
    -- Basement Seance | existing export description
    (1665258, 'lyl', 'lyl-basement-seance', 'An eclectic record collection exploration accompanied by personal and sometimes fantastical stories.', NULL),
    -- Wish You Could Hear | https://radio.cfrc.ca/programs
    (1667934, 'cfrc', 'cfrc-wish-you-could-hear', 'A genre-spanning personal music selection, ranging across rock, indie, alternative, pop, folk, R&B and hip-hop.', NULL),
    -- Tigersushi | existing export description
    (1668856, 'rinse-france', 'rinse-france-tigersushi', 'Tigersushi label selections connect its releases to musical influences, classics and unfamiliar discoveries across many genres.', NULL),
    -- Alternative Stew | existing export description
    (1670935, 'kzsu', 'kzsu-alternative-stew', 'New and underground indie and alternative music from the Bay Area, Seattle and Iceland, alongside punk, funk, R&B, hip-hop, folk and metal. Guest students share music, and Icelandic language features add a playful twist.', NULL),
    -- Buford J. Sharkley Presents: As Told to Hervey Okkles | https://kzsu.stanford.edu/schedule/
    (1676672, 'kzsu', 'kzsu-buford-j-sharkley-presents-as-told-to-hervey-okkles', 'A deliberately offbeat music selection with a comic presentation and an emphasis on surf-inspired sounds and slide guitar.', NULL),
    -- Astrology Show - Cosmic Connections | existing export description
    (1682087, 'ckdu', 'ckdu-astrology-show-cosmic-connections', 'A discussion of astrology, weekly celestial events and their interpretations, including astrological charts and forecasts.', NULL),
    -- Beats, Sleep, Repeat | existing export description
    (1682249, 'kfai', 'kfai-beats-sleep-repeat', 'Chilean DJ TaliaKnight shares a relaxed, genre-crossing mix of hip-hop beats, house, jungle, Spanish-language pop, Afrobeats and other favourites.', NULL),
    -- Roman Delore | existing export description
    (1683123, 'rinse-france', 'rinse-france-roman-delore', 'Underground electronic selections exploring techno, experimental music and ambient soundscapes.', NULL),
    -- Kingston Live | https://radio.cfrc.ca/programs/106; https://www.cjai.ca/archive/shows/kingston-live; https://www.kingstonlive.ca/podcasts
    (1683651, 'cfrc', 'cfrc-kingston-live', 'A guide to Kingston''s live music scene and upcoming local events, with conversations involving people who make the city''s music culture.', 'https://www.kingstonlive.ca/podcasts'),
    -- Spice Rack | existing export description
    (1694458, 'threed', 'threed-spice-rack', 'Eclectic indie and alternative music, including classics and emerging artists, with an emphasis on music by women and young people.', NULL),
    -- Voodoo Vinyl | https://threedradio.com/program/voodoo-vinyl/
    (1694459, 'threed', 'threed-voodoo-vinyl', 'Themed explorations of 20th-century recorded music spanning blues, country, jazz, rock and progressive rock.', NULL),
    -- Top 20+1 | existing export description
    (1694461, 'threed', 'threed-top-20-1', 'A countdown of the station’s most-played recent album releases, spanning many musical genres and featuring rotating presenters.', NULL),
    -- Three D Lounge | existing export description
    (1694462, 'threed', 'threed-three-d-lounge', 'Laid-back jazz, lounge music and Western swing from the last century.', NULL),
    -- The Whole Kit and Caboodle | https://threedradio.com/program/the-whole-kit-and-caboodle/
    (1694463, 'threed', 'threed-the-whole-kit-and-caboodle', 'An eclectic music mix spanning several eras, including indie rock, classic pop, alternative music and international selections.', NULL),
    -- The Vanishing Point | existing export description
    (1694464, 'threed', 'threed-the-vanishing-point', 'Experimental music from early Dada and musique concrète to ambient, electronica, industrial, noise, EBM, neo-folk and unconventional spoken word.', NULL),
    -- The Sound of Muesli | https://threedradio.com/program/the-sound-of-muesli/2026-01-15/
    (1694465, 'threed', 'threed-the-sound-of-muesli', 'A humorous breakfast music programme with Pete and Tones, combining tunes with surf reports and Australian football talk.', NULL),
    -- The RaT | existing export description
    (1694466, 'threed', 'threed-the-rat', 'A disability-led arts and culture show from Tutti Arts, featuring interviews, music and news about local disability arts.', NULL),
    -- The Prison Request Show | existing export description
    (1694467, 'threed', 'threed-the-prison-request-show', 'A music request and dedication programme for prisoners and their families.', NULL),
    -- The Passenger | https://threedradio.com/program/the-passenger/
    (1694468, 'threed', 'threed-the-passenger', 'A rotating showcase of music and perspectives selected and presented by guest artists from the local creative community.', NULL),
    -- The Mysterioso Show | https://threedradio.com/program/the-mysterioso-show/2025-12-09/
    (1694469, 'threed', 'threed-the-mysterioso-show', 'An unpredictable mix of experimental music, underground rock and punk, soul and funk.', NULL),
    -- The Holding Pattern | existing export description
    (1694470, 'threed', 'threed-the-holding-pattern', 'Diverse music selections spotlighting new releases alongside neglected and rediscovered older recordings.', NULL),
    -- The Great Unwash3d | https://threedradio.com/program/the-great-unwash3d/
    (1694471, 'threed', 'threed-the-great-unwash3d', 'Eclectic alternative and electronic selections, including dream pop and atmospheric electronic music.', NULL),
    -- The Environment Show | existing export description
    (1694472, 'threed', 'threed-the-environment-show', 'Interviews and discussion of environmental issues, peace and social justice, from renewable energy and emerging technology to economics, politics and activism.', NULL),
    -- The DNA Lounge | existing export description
    (1694473, 'threed', 'threed-the-dna-lounge', 'Obscure records and unusual vinyl selections across tempos, including Brian Eno.', NULL),
    -- The B-Side with Kelly | existing export description
    (1694474, 'threed', 'threed-the-b-side-with-kelly', 'An energetic mix of garage rock, punk, post-punk and indie pop from the 1960s to contemporary releases.', NULL),
    -- Technicolour Dreaming | existing export description
    (1694475, 'threed', 'threed-technicolour-dreaming', 'Psychedelic music and unusual rarities from the 1960s onwards, incorporating surf, beat, electronic music, pop, punk and motorik sounds.', NULL),
    -- Street Beat | existing export description
    (1694476, 'threed', 'threed-street-beat', 'Rock across subgenres including psychedelia, new wave, garage, alternative, post-punk and classic rock.', NULL),
    -- Steppin\' Out | existing export description
    (1694478, 'threed', 'threed-steppin-out', 'A showcase of music from Black American artists.', NULL),
    -- Spacejam Radio | https://threedradio.com/program/spacejam-radio/2025-12-29/
    (1694479, 'threed', 'threed-spacejam-radio', 'New and alternative sounds spanning indie music, electronica, experimental pop and hip-hop.', NULL),
    -- Sonic Seasoning | https://threedradio.com/program/sonic-seasoning/
    (1694480, 'threed', 'threed-sonic-seasoning', 'Rhythm- and melody-driven music from past and present, including alternative and indie rock.', NULL),
    -- Snooze Button w/Sonia | existing export description
    (1694481, 'threed', 'threed-snooze-button-w-sonia', 'A feel-good, gently paced Sunday morning mix of shoegaze, indie pop, trip-hop, dance music and disco.', NULL),
    -- Snooze Button w/Miss Lyndal Jay | existing export description
    (1694482, 'threed', 'threed-snooze-button-w-miss-lyndal-jay', 'Eclectic, upbeat Sunday music ranging from funk and pop to shoegaze and trip-hop.', NULL),
    -- Smash it up | existing export description
    (1694483, 'threed', 'threed-smash-it-up', 'Guitar-heavy classic metal, heavy rock and punk.', NULL),
    -- Simple Sounds | existing export description
    (1694484, 'threed', 'threed-simple-sounds', 'Local and Australian music including new releases, show-going recommendations, older classics and listener requests.', NULL),
    -- Seriously Straight Totally Twisted | existing export description
    (1694486, 'threed', 'threed-seriously-straight-totally-twisted', 'Personal music stories and a varied mix of local and international artists, spanning driving rock, indie, singer-songwriters, blues, alternative, grunge and psychedelia.', NULL),
    -- Roots and Branches | https://threedradio.com/program/roots-and-branches/2026-03-26/ | https://rootsandbranchesaustralia.wordpress.com/
    (1694487, 'threed', 'threed-roots-and-branches', 'A wide-ranging folk and roots music programme spanning eras, countries and acoustic, electric and electronic styles, with interviews and occasional live performances.', 'https://rootsandbranchesaustralia.wordpress.com/'),
    -- Reverb with Matina | existing export description
    (1694488, 'threed', 'threed-reverb-with-matina', 'Alternative country outside the mainstream, including cowpunk, outlaw country and related Australian and international Americana.', NULL),
    -- Reverb with Sue | https://threedradio.com/program/reverb/
    (1694489, 'threed', 'threed-reverb-with-sue', 'A varied mix of rock and soul, with blues and international rhythmic music.', NULL),
    -- Raw Like Sushi | existing export description
    (1694490, 'threed', 'threed-raw-like-sushi', 'An eclectic groove-focused mix of Afro-influenced music, jazz, funk, soul, disco and beats, combining discoveries with familiar favourites.', NULL),
    -- Radio Radio Radio | existing export description
    (1694492, 'threed', 'threed-radio-radio-radio', 'A playful, personal mix of alternative, indie and electronic music highlighting the Adelaide scene.', NULL),
    -- Proud to be Loud | existing export description
    (1694493, 'threed', 'threed-proud-to-be-loud', 'A heavy-metal retrospective centred on 1980s metal while also exploring earlier and later styles.', NULL),
    -- Powersurge | existing export description
    (1694494, 'threed', 'threed-powersurge', 'Local, Australian and international heavy metal selected for a high-energy listening experience.', NULL),
    -- Popular To Contrary Belief | https://threedradio.com/program/popular-to-contrary-belief/
    (1694495, 'threed', 'threed-popular-to-contrary-belief', 'A varied mix of older favourites and new discoveries with an emphasis on alternative rock and obscure tracks.', NULL),
    -- Oscillate Wildly | existing export description
    (1694496, 'threed', 'threed-oscillate-wildly', 'A deliberately unpredictable journey from ambient instrumentals to raw rock-and-roll, blending rediscovered older recordings, new releases and occasional guests.', NULL),
    -- Offbeat | existing export description
    (1694497, 'threed', 'threed-offbeat', 'World music from a variety of international musical traditions.', NULL),
    -- Odd Socks Drawer | existing export description
    (1694498, 'threed', 'threed-odd-socks-drawer', 'Mix-and-match music programming featuring new releases, artist interviews, vinyl sets and in-depth looks at musicians'' catalogues.', NULL),
    -- Nowhere Fast | existing export description
    (1694499, 'threed', 'threed-nowhere-fast', 'A genre-hopping mix of alternative pop, post-punk and more experimental sounds, alongside friendly conversation about Adelaide youth culture and popular culture.', NULL),
    -- Neighbourhood Watch | https://threedradio.com/program/neighbourhood-watch/
    (1694500, 'threed', 'threed-neighbourhood-watch', 'An eclectic Friday-evening music show spanning alternative, dance, jazz and international music with a playful, offbeat spirit.', NULL),
    -- Mondo Trasho | existing export description
    (1694501, 'threed', 'threed-mondo-trasho', 'Alternative rock-and-roll with catchy, deliberately offbeat tracks and information about local concerts.', NULL),
    -- Magic 8 Ball | existing export description
    (1694502, 'threed', 'threed-magic-8-ball', 'Music, conversation, reviews and interviews, with a regular segment devoted to cinema.', NULL),
    -- Local Fruit And Veg | existing export description
    (1694503, 'threed', 'threed-local-fruit-and-veg', 'Relaxed indie music showcasing emerging homegrown Adelaide and Australian artists.', NULL),
    -- Local and Live | existing export description
    (1694504, 'threed', 'threed-local-and-live', 'Local music from the Adelaide scene and touring artists visiting the region.', NULL),
    -- Living After Midday | existing export description
    (1694505, 'threed', 'threed-living-after-midday', 'A music programme progressing from softer selections to heavier sounds.', NULL),
    -- Little Saturday Morning | existing export description
    (1694506, 'threed', 'threed-little-saturday-morning', 'A lively, uplifting, genre-spanning mix of Adelaide, interstate Australian and international music.', NULL),
    -- Lawnmower Music | https://threedradio.com/program/lawnmower-music/
    (1694507, 'threed', 'threed-lawnmower-music', 'A mixed music show spanning alternative rock, blues, funk, post-punk, progressive rock, psychedelia and soul.', NULL),
    -- Just Drive, She Said | existing export description
    (1694508, 'threed', 'threed-just-drive-she-said', 'Driving, gritty garage rock, post-punk, no wave, indie and related rock-and-roll selections.', NULL),
    -- Juke Box Jungle | existing export description
    (1694509, 'threed', 'threed-juke-box-jungle', 'An eclectic crate-digging journey spanning electronic music, folk, Britpop, progressive rock, reggae, punk, blues, psychedelia, surf, metal, soul and hip-hop.', NULL),
    -- It\'s Always Rock\'n\'Roll | https://threedradio.com/program/its-always-rocknroll/
    (1694510, 'threed', 'threed-it-s-always-rock-n-roll', 'Wild international punk and rock-and-roll from less familiar underground artists.', NULL),
    -- Instromania! | https://threedradio.com/program/instromania/
    (1694511, 'threed', 'threed-instromania', 'Instrumental rock-and-roll, rockabilly and surf, with an emphasis on energetic guitar and saxophone music.', 'https://www.facebook.com/Instromania3DRadio'),
    -- Hybrid Dawns | https://threedradio.com/program/hybrid-dawns/
    (1694512, 'threed', 'threed-hybrid-dawns', 'A varied morning show spanning new pop, alternative rock, punk, metal, beats and experimental dance music.', NULL),
    -- Groovin\' with Sister T | existing export description
    (1694515, 'threed', 'threed-groovin-with-sister-t', 'Contemporary jazz and blues with funk, soul, new releases and mellow, rare grooves.', NULL),
    -- Gospel Breakfast of Champions | https://threedradio.com/program/gospel-breakfast-of-champions/
    (1694516, 'threed', 'threed-gospel-breakfast-of-champions', 'An offbeat, atmospheric Sunday morning mix of psychedelic and experimental music from the station''s library.', NULL),
    -- Frontears | existing export description
    (1694517, 'threed', 'threed-frontears', 'An eclectic selection from the station''s catalogue, blending old favourites, new local music and forgotten tracks.', NULL),
    -- Four Larks and a Wren | existing export description
    (1694519, 'threed', 'threed-four-larks-and-a-wren', 'An eclectic music programme spanning acoustic music, pop, rock, garage, punk, jazz, international music, electronics and funk.', NULL),
    -- Follow the Sound | existing export description
    (1694520, 'threed', 'threed-follow-the-sound', 'Garage rock, psychedelia, prog, punk and post-punk from the 1960s to the present, spanning familiar favourites and overlooked records with an emphasis on Australian and local bands.', NULL),
    -- Elevate | existing export description
    (1694521, 'threed', 'threed-elevate', 'A community broadcasting training programme featuring young adult presenters from Adelaide’s eastern suburbs as they develop their radio skills.', NULL),
    -- Critical Mess | https://threedradio.com/program/critical-mess/2026-01-02/
    (1694522, 'threed', 'threed-critical-mess', 'An eclectic late-night music selection with an irreverent sense of humour, ranging across soul, rock, folk, pop, novelty records and more.', NULL),
    -- Crash Course In Sanity | https://threedradio.com/program/crash-course-in-sanity/
    (1694523, 'threed', 'threed-crash-course-in-sanity', 'Alternative and indie music ranging from mellow singer-songwriter material to energetic guitar pop and rock, with local artists in the mix.', NULL),
    -- Caramel Wednesdae | https://threedradio.com/program/caramel-wednesdae/
    (1694524, 'threed', 'threed-caramel-wednesdae', 'A decidedly offbeat mix of rock, punk, post-punk, experimental music and occasional unexpected stylistic detours.', NULL),
    -- Blues Power | https://bluespoweradelaide.blogspot.com/
    (1694525, 'threed', 'threed-blues-power', 'An expansive survey of blues from early Mississippi Delta recordings to contemporary releases, featuring Australian musicians and artists playing in Adelaide.', 'https://bluespoweradelaide.blogspot.com/'),
    -- Best Kept Secret | existing export description
    (1694526, 'threed', 'threed-best-kept-secret', 'A hip-hop programme focused on authentic rap music and the local hip-hop scene.', NULL),
    -- Audio File | https://threedradio.com/program/audio-file/
    (1694528, 'threed', 'threed-audio-file', 'A broad, freewheeling mix of local and international music, spanning jazz, blues, indie, electronic sounds, beats and reggae.', NULL),
    -- Arts Garden | existing export description
    (1694529, 'threed', 'threed-arts-garden', 'Adelaide arts and culture explored through conversations with creative practitioners, covering exhibitions, film, theatre, dance, literature, music and local events.', NULL),
    -- AdLib | existing export description
    (1694530, 'threed', 'threed-adlib', 'An upbeat midweek mix of recent and older releases, bringing together Australian and international music.', NULL),
    -- Songs For Ugly Girls | existing export description
    (1694531, 'threed', 'threed-songs-for-ugly-girls', 'Alternative music centred on artists who are not men.', NULL),
    -- Past Your Bedtime | existing export description
    (1694532, 'threed', 'threed-past-your-bedtime', 'An exploratory late-night selection of unconventional sounds, with local and femme-led music at its heart.', NULL),
    -- Zur Wahl | https://www.radioblau.de/sendung/freier-sendeplatz-4231/
    (1694541, 'blau', 'blau-zur-wahl', 'Conversations about elections and politics.', NULL),
    -- QuaBis | https://www.radioblau.de/en/stream/?blau_broadcast=108738
    (1694542, 'blau', 'blau-quabis', 'Perspectives from an inclusive education team, addressing everyday life and issues surrounding inclusive higher education and participation.', NULL),
    -- Contemporary Oldschool | https://www.mixcloud.com/contemporaryoldschool/
    (1694543, 'blau', 'blau-contemporary-oldschool', 'A freewheeling live DJ set connecting post-punk, jazz, pop, indie, reggae, funk, hip-hop and wave across eras.', 'https://www.mixcloud.com/contemporaryoldschool/'),
    -- Common Voices Radio | https://commonvoices.radiocorax.de/about-us
    (1694544, 'blau', 'blau-common-voices-radio', 'Multilingual community radio created by refugees and migrants in and around Halle, discussing migration, local culture and issues relevant to refugee communities.', 'https://commonvoices.radiocorax.de/'),
    -- Freies Feature | https://www.radioblau.de/sendung/2021-03-11/Show%20972%3A%20Variations%20on%20a%20Topography%20by%20Lia%20Kohl%20for%20Wave%20Farm/www.subardo.de/?blau_start=2026-10-30
    (1694545, 'blau', 'blau-freies-feature', 'A rotating selection of independently produced radio features and documentaries, covering topics such as historical events, politics and culture.', NULL),
    -- Radia fm | https://archiv.woxx.lu/1791-1800/1797/1797WOXXKOMPLETT.pdf#page=16; https://radiosoundart.wordpress.com/resources/radia/
    (1694546, 'blau', 'blau-radia-fm', 'Experimental radio art from an international network of independent stations, ranging from soundscapes and noise to documentaries, talks and performances.', NULL),
    -- Enttäuschung – Über den Zustand der Kritik | existing export description
    (1694547, 'blau', 'blau-enttauschung-uber-den-zustand-der-kritik', 'A discussion of the possibilities and limits of criticism today, exploring different approaches to critical thought.', NULL),
    -- Maximum Rocknroll Radio | https://www.maximumrocknroll.com/radio/
    (1694548, 'blau', 'blau-maximum-rocknroll-radio', 'A globally sourced mix of DIY punk, garage rock, hardcore and other underground punk sounds, presented by rotating DJs.', 'https://www.maximumrocknroll.com/radio/'),
    -- Persona non Grata | existing export description
    (1694549, 'blau', 'blau-persona-non-grata', 'Music journalism featuring critical album discussions, tracks and artist biographies, independent record label profiles and occasional regional or festival specials.', NULL),
    -- Filmriss – das Kinomagazin | existing export description
    (1694550, 'blau', 'blau-filmriss-das-kinomagazin', 'Film news and reviews, interviews with filmmakers, reports from festivals and the local cinema scene, plus home viewing recommendations and film history.', NULL),
    -- Bad News | existing export description
    (1694551, 'blau', 'blau-bad-news', 'International news and commentary produced by a network of anarchist and anti-authoritarian radio stations.', NULL),
    -- KiPPE | existing export description
    (1694552, 'blau', 'blau-kippe', 'A socially engaged street-magazine program linked to a community self-help initiative for people experiencing homelessness.', NULL),
    -- One SlowHand Sounds – Feine Reworks im Remix | existing export description
    (1694553, 'blau', 'blau-one-slowhand-sounds-feine-reworks-im-remix', 'Electronic music focused on remixes and reworked tracks.', NULL),
    -- In den Bergen Armeniens | existing export description
    (1694554, 'blau', 'blau-in-den-bergen-armeniens', 'Discussion of the situation in Armenia.', NULL),
    -- The Football Show – with Luca & Gideon | existing export description
    (1694555, 'blau', 'blau-the-football-show-with-luca-gideon', 'A lively and approachable NFL discussion covering recent games, important news, upcoming fixtures and explanations for newcomers, with music.', NULL),
    -- Knastmusik | existing export description
    (1694556, 'blau', 'blau-knastmusik', 'Musical requests and greeting messages connecting incarcerated people with family and friends, together with discussion of prison-related issues.', NULL),
    -- Gute Laune Gold | existing export description
    (1694557, 'blau', 'blau-gute-laune-gold', 'Little-heard German-language schlager from the 1960s and 1970s, including oddities influenced by beat music, disco, funk and soul.', NULL),
    -- Morgenmagazin | existing export description
    (1694558, 'blau', 'blau-morgenmagazin', 'A morning magazine featuring interviews, politics, arts and culture features and event tips.', NULL),
    -- Aus der Bibliothek | https://www.radioblau.de/sendung/aus-der-bibliothek-161/
    (1694559, 'blau', 'blau-aus-der-bibliothek', 'Live programming from Leipzig''s municipal libraries and libraries elsewhere.', NULL),
    -- Ca dit quoi | https://www.radioblau.de/en/sendung/2020-10-10/zonic-radio-show/?blau_start=2026-10-28
    (1694560, 'blau', 'blau-ca-dit-quoi', 'Music and personal conversations from Franco-German student exchange participants, exploring education, universities and social issues such as protests in France.', NULL),
    -- Ittys Radioséance | existing export description
    (1694561, 'blau', 'blau-ittys-radioseance', 'Political and social commentary using the imaginative device of a séance to revisit history and explore emancipatory ideas and alternative perspectives.', NULL),
    -- jung & blau | existing export description
    (1694562, 'blau', 'blau-jung-blau', 'Radio made by children and young people through Leipzig''s audio and media project workshop, featuring their own creative productions.', NULL),
    -- Songs, Chansons und befreundete Lieder | https://www.radioblau.de/redaktion/songs-und-chansons/
    (1694563, 'blau', 'blau-songs-chansons-und-befreundete-lieder', 'Classical, political and cabaret chansons, contemporary singer-songwriters and text-focused music, emphasizing German-language songs and songwriter interviews while exploring other traditions.', NULL),
    -- Stein schleift Schere | existing export description
    (1694564, 'blau', 'blau-stein-schleift-schere', 'Unpredictable, genre-crossing music presented by a DJ duo, with occasional psychological or political themes and guest appearances.', NULL),
    -- Wutpilger Streifzüge | existing export description
    (1694565, 'blau', 'blau-wutpilger-streifzuge', 'Critical and reflective exploration of politics, culture, society and historical experience, with a poetic approach.', NULL),
    -- Fahrt ins Blaue | existing export description
    (1694566, 'blau', 'blau-fahrt-ins-blaue', 'Themed musical journeys that combine familiar and unfamiliar discoveries, sometimes informative and sometimes emotionally evocative.', NULL),
    -- Kulturtrabant | existing export description
    (1694567, 'blau', 'blau-kulturtrabant', 'On-location radio from a mobile Trabant car, featuring parties, cultural events and interviews with unexpected guests.', NULL),
    -- Stammtisch von Herrn Krause seiner Frau | https://www.radioblau.de/redaktion/stammtisch-von-herrn-krause-seiner-frau/
    (1694568, 'blau', 'blau-stammtisch-von-herrn-krause-seiner-frau', 'Casual roundtable conversation from the regulars of an unconventional pub in Leipzig''s Connewitz neighborhood.', NULL),
    -- Mittagspause | existing export description
    (1694569, 'blau', 'blau-mittagspause', 'Midday conversations about daily life and current happenings in Leipzig.', NULL),
    -- Techtonic | existing export description
    (1694570, 'blau', 'blau-techtonic', 'Conversations examining society''s movement toward a digital future and the impact of technology on everyday life.', NULL),
    -- Echo Leipzig | existing export description
    (1694571, 'blau', 'blau-echo-leipzig', 'Multilingual programming by refugees and migrants in Leipzig, covering lived experiences, struggles, culture and politics.', NULL),
    -- Aktuell | existing export description
    (1694572, 'blau', 'blau-aktuell', 'An evening magazine featuring interviews, political and cultural features, and event tips.', NULL),
    -- Rastashock | existing export description
    (1694589, 'radioz', 'radioz-rastashock', 'An exploration of reggae from its roots to the latest dancehall, dub and other Caribbean sounds, including interviews and news from the Jamaican and global scenes.', NULL),
    -- Jazz und mehr | existing export description
    (1694590, 'radioz', 'radioz-jazz-und-mehr', 'Adventurous contemporary jazz and related improvised music, combining new releases with historical context and profiles of musicians and labels.', NULL),
    -- Latinotopia | https://www.radio-z.net/latinotopia/
    (1694591, 'radioz', 'radioz-latinotopia', 'Interviews and reports about Latin American communities living in Germany, exploring migrants'' experiences, identities and life in the diaspora.', 'https://www.latinotopia.net'),
    -- Onda Latina | existing export description
    (1694596, 'radioz', 'radioz-onda-latina', 'A bilingual German-Spanish programme exploring music and cultural traditions from Spanish-speaking countries, alongside practical information for migrants.', NULL),
    -- Özgür Radyo | existing export description
    (1694601, 'radioz', 'radioz-ozgur-radyo', 'Weekly news and commentary from Germany and Turkey, with local issues, interviews, music and conversations with artists and community organisations.', NULL),
    -- Powerplay | existing export description
    (1694607, 'radioz', 'radioz-powerplay', 'A lively assortment of independent music with witty commentary and background information on the records and artists.', NULL),
    -- Rock in Black | existing export description
    (1694611, 'radioz', 'radioz-rock-in-black', 'Rock classics and new releases, spotlighting forgotten and lesser-known artists through vinyl, CD selections, musical stories and political context.', NULL),
    -- Sendeloch | existing export description
    (1694612, 'radioz', 'radioz-sendeloch', 'A knowingly irreverent celebration of musical kitsch, eccentric recordings and gloriously questionable taste, where entertainment matters more than prestige.', NULL),
    -- Sonntag am Nachmittag | existing export description
    (1694615, 'radioz', 'radioz-sonntag-am-nachmittag', 'A vinyl-led exploration of neglected twentieth-century music, with each edition typically centred on an artist, place, style or musical movement.', NULL),
    -- Neuland | existing export description
    (1694619, 'radioz', 'radioz-neuland', 'A selective guide to new records, ranging from singer-songwriter and guitar music to electronic sounds and hip-hop, accompanied by reviews and artist information.', NULL),
    -- Radio Face | existing export description
    (1694629, 'radioz', 'radioz-radio-face', 'Conversations introducing local people active in social, political and volunteer work, with an emphasis on their contributions to the city.', NULL),
    -- Wetter | existing export description
    (1694632, 'radioz', 'radioz-wetter', 'A local weather discussion for Nuremberg, explaining atmospheric conditions, upcoming forecasts and longer-range possibilities using weather models.', NULL),
    -- Nachtschicht | existing export description
    (1694636, 'radioz', 'radioz-nachtschicht', 'A hosted late-night gathering for night owls, with indie guitar music, punk, rock and related sounds.', NULL),
    -- Castrop Rauxel | existing export description
    (1694644, 'radioz', 'radioz-castrop-rauxel', 'A lively magazine programme mixing music, live bands, conversation, information and entertainment.', NULL),
    -- Stoffwechsel | existing export description
    (1694652, 'radioz', 'radioz-stoffwechsel', 'Current affairs and culture beyond the mainstream, with interviews, reports and features on social movements, queer life, climate activism, local arts and politics, alongside independent music.', NULL),
    -- Admas | existing export description
    (1694729, 'radioz', 'radioz-admas', 'News and background reports on African current affairs, particularly the Horn of Africa, presented mainly in German and occasionally in English or Amharic.', NULL),
    -- Analog-Werkstatt | existing export description
    (1694737, 'radioz', 'radioz-analog-werkstatt', 'An exploration of analogue technology and culture, explaining older radio and hi-fi equipment, techniques and their practical applications.', NULL),
    -- Lokale Leidenschaften | existing export description
    (1694747, 'radioz', 'radioz-lokale-leidenschaften', 'A showcase of musicians from the wider Nuremberg region, from newcomers to established artists, featuring interviews, acoustic performances and live concerts.', NULL),
    -- Radio Gays | existing export description
    (1694756, 'radioz', 'radioz-radio-gays', 'A queer community affairs programme with researched reporting and interviews on issues relevant to LGBTQ+ people in the Middle Franconia region.', NULL),
    -- Zosh | existing export description
    (1694761, 'radioz', 'radioz-zosh', 'An energetic heavy music show spanning speed, thrash, black, death, doom and progressive metal alongside punk, hardcore, industrial and hard rock, with reviews, interviews and listener charts.', NULL),
    -- Akte XX | existing export description
    (1694770, 'radioz', 'radioz-akte-xx', 'A platform for women in music, literature and other creative fields, presenting interviews, features and focused profiles of artists and their work.', NULL),
    -- Corazón de Tango | existing export description
    (1694778, 'radioz', 'radioz-corazon-de-tango', 'A bilingual German-Spanish exploration of contemporary tango and adjacent styles, combining new music with artist interviews, cultural history and coverage of local and international tango scenes.', NULL),
    -- Raprezent | existing export description
    (1694786, 'radioz', 'radioz-raprezent', 'Hip-hop and rap from Nuremberg and around the world, combining music with artist interviews and focused discussions of particular records, performers and developments in hip-hop culture.', NULL),
    -- alfa-beet | https://www.radiox.de/sendungen/alfa-beet
    (1694922, 'radiox', 'radiox-alfa-beet', 'A playful phone-in music guessing game in which artists share a starting letter chosen by listeners, yielding unpredictable selections from across genres.', 'https://www.alfa-beet.de'),
    -- Vanilleclub | https://www.radiox.de/sendungen/vanilleclub
    (1694923, 'radiox', 'radiox-vanilleclub', 'An eccentric rotating collection of rare 1960s beat, psychedelia, local independent music and Latin dance music, with participatory phone-in sessions and occasional live entertainment.', 'https://www.vanilleclub.de'),
    -- the supernova corp. | https://www.radiox.de/sendungen/the-supernova-corp
    (1694924, 'radiox', 'radiox-the-supernova-corp', 'An independent music magazine spotlighting a different record label each month, focusing on garage rock, psychedelia, electronica, wave and post-punk.', 'https://cultur.social/@supernova'),
    -- Gallusfenster | https://www.radiox.de/sendungen/gallusfenster
    (1694925, 'radiox', 'radiox-gallusfenster', 'Interviews and community discussion offering a window into Frankfurt''s Gallus, Gutleut and Griesheim neighbourhoods, from local arts and civic groups to migration and social issues.', 'https://www.gallustheater.de/php/radio'),
    -- Öder Abend | https://www.radiox.de/sendungen/sondersendungen; https://www.radiox.de/sendungen/oeder-abend/playlists
    (1694926, 'radiox', 'radiox-oder-abend', 'A relaxed, music-led selection inspired by John Peel''s genre-crossing approach, featuring guitar music and other discoveries beyond the charts, often with guests from Frankfurt''s arts scene.', NULL),
    -- RadioSUB | https://www.radiox.de/sendungen/radiosub
    (1694927, 'radiox', 'radiox-radiosub', 'LGBTQ+ news and culture, with interviews, political and social commentary, community issues and recommendations for events and television.', 'https://www.radiosub.de'),
    -- Frantic Fork | https://www.radiox.de/sendungen/frantic-fork
    (1694928, 'radiox', 'radiox-frantic-fork', 'A guide to new electronica and club tracks, featuring interviews with local and international artists, producers and labels, alongside discussion of club culture and politics.', 'https://www.facebook.com/FranticFork'),
    -- superstar rotation | existing export description
    (1694929, 'radiox', 'radiox-superstar-rotation', 'Independent music curation with rotating presenters, inventive themes and a focus on neglected artists, overlooked genres and new discoveries beyond passing trends.', NULL),
    -- SISU-Radio | https://sisu-radio.de/sisu-radio-info
    (1694930, 'radiox', 'radiox-sisu-radio', 'A Finnish community and culture magazine with music ranging from Finnish tango and schlager to hard rock, jazz and classical, plus interviews, sports and cultural news.', 'https://sisu-radio.de/'),
    -- Venus Lounge | https://www.radiox.de/sendungen/venus-lounge
    (1694931, 'radiox', 'radiox-venus-lounge', 'A warm, eclectic music selection spanning decades, with rediscovered classics, contemporary pop, electronica, folk, indie and rock.', 'https://venus-lounge.blogspot.com'),
    -- VirusMusikRadio | existing export description
    (1694932, 'radiox', 'radiox-virusmusikradio', 'Music and news from Frankfurt and the Rhine-Main region''s independent band scene, featuring emerging and underrepresented musicians alongside international releases.', NULL),
    -- Rätsel mit Hausmeistern | https://www.radiox.de/sendungen/raetsel-mit-hausmeistern
    (1694933, 'radiox', 'radiox-ratsel-mit-hausmeistern', 'A humorous interactive quiz where listeners phone in to answer riddles, untangle clues and compete for points with the hosts.', 'https://www.alfa-beet.de'),
    -- Fritz deutschlanD e.V. 2024 | https://www.radiox.de/sendungen/fritz-deutschland
    (1694934, 'radiox', 'radiox-fritz-deutschland-e-v-2024', 'An experimental arts programme blending music, text, interviews and stories about cultural and creative projects in Frankfurt and around the world.', 'https://fritzdev.de'),
    -- Der Himmel geht weiter | existing export description
    (1694935, 'radiox', 'radiox-der-himmel-geht-weiter', 'Four rotating music selections exploring the less commercial corners of rock and pop, from garage rock, indie guitars and Americana to classic soul, funky electronic music and avant-garde sounds.', NULL),
    -- The Jazzmadass Radioshow | https://www.radiox.de/sendungen/the-jazzmadass-radioshow
    (1694936, 'radiox', 'radiox-the-jazzmadass-radioshow', 'New releases and rediscoveries selected for their grooves, encompassing soul, funk, jazz, house, techno, electronica and adventurous pop.', 'https://www.facebook.com/jazzmadassradiopage'),
    -- Benny V | https://www.rinse.fm/episodes/benny-v-25-09-2025-1700
    (1694937, 'kool', 'kool-benny-v', 'Drive-time drum and bass and jungle mixes, including rolling rhythms, guest DJs and occasional conversations with figures from the UK rave scene.', NULL),
    -- Bailey | existing export description
    (1694938, 'kool', 'kool-bailey', 'A selection of drum and bass exploring the darker, heavier side of the genre.', NULL),
    -- Ant TC1 presents Dispatch Recordings | https://linktr.ee/dispatchrecordings
    (1694939, 'kool', 'kool-ant-tc1-presents-dispatch-recordings', 'Drum and bass selected by Ant TC1, showcasing music from Dispatch Recordings and featuring label artists and guest mixes.', 'https://linktr.ee/dispatchrecordings'),
    -- Crucast | existing export description
    (1694940, 'kool', 'kool-crucast', 'Underground UK bass and dance music selected by the CruCast collective.', NULL),
    -- Crate Classics | https://www.rinse.fm/episodes/crate-classics-16-01-2026-1400
    (1694941, 'kool', 'kool-crate-classics', 'Drum and bass, jungle and liquid mixes from producer duo Crate Classics, highlighting current club cuts and classic sounds.', NULL),
    -- Chinese Daughter | existing export description
    (1694944, 'kool', 'kool-chinese-daughter', 'Vinyl-only DJ mixes spanning original and contemporary jungle, bass-heavy old-school rave, hardcore and breakbeats.', NULL),
    -- Chef presents Identity Sessions | https://www.rinse.fm/episodes/chef-presents-identity-sessions-09-04-2025-1900
    (1694945, 'kool', 'kool-chef-presents-identity-sessions', 'Liquid and rolling drum and bass, jungle and guest appearances from artists and labels in the scene.', NULL),
    -- Bryan Gee | existing export description
    (1694946, 'kool', 'kool-bryan-gee', 'Drum and bass selections guided by veteran tastemaker Bryan Gee, drawing on a deep collection of dubplates and decades in rave culture.', NULL),
    -- DJ Uno | https://www.rinse.fm/episodes/dj-uno-12-07-2026-2200
    (1694947, 'kool', 'kool-dj-uno', 'Drum and bass mixes from DJ Uno and MC Melo-D, moving through rollers, liquid and jump-up.', NULL),
    -- DJ Patife | https://www.rinse.fm/shows/dj-patife; https://www.rinse.fm/episodes/dj-patife-07-03-2026-1600
    (1694948, 'kool', 'kool-dj-patife', 'Liquid drum and bass with Brazilian influences, including the fusion of samba and drum and bass known as sambass.', NULL),
    -- DJ Flight | existing export description
    (1694950, 'kool', 'kool-dj-flight', 'Underground drum and bass selected by DJ Flight, with a focus on genre innovation and eclectic producers.', NULL),
    -- DJ Brockie | https://www.mixesdb.com/w/1999-03-07_-_Brockie_%40_Kool_FM
    (1694951, 'kool', 'kool-dj-brockie', 'Veteran Kool FM DJ Brockie delivers jungle and drum and bass DJ mixes rooted in the British pirate-radio scene.', NULL),
    -- GAIA | existing export description
    (1694953, 'kool', 'kool-gaia', 'Minimal and underground drum and bass mixes, often featuring guest DJs and MCs.', NULL),
    -- Future Flavas with Profile | existing export description
    (1694954, 'kool', 'kool-future-flavas-with-profile', 'Jump-up drum and bass selected by established DJ and producer Profile.', NULL),
    -- Funky Flirt | https://www.rinse.fm/episodes/funky-flirt-15-12-2026-0700
    (1694955, 'kool', 'kool-funky-flirt', 'Old-school jungle and drum and bass selections from a veteran of the original UK rave scene, including occasional guest mixes.', NULL),
    -- Flexout Audio | existing export description
    (1694956, 'kool', 'kool-flexout-audio', 'A label-focused showcase of deeper drum and bass sounds from Flexout Audio.', NULL),
    -- Enta | https://www.rinse.fm/episodes/enta-01-12-2026-2300
    (1694957, 'kool', 'kool-enta', 'High-energy, darker drum and bass mixing jump-up, neurofunk, techstep and darkstep, frequently featuring guest producers.', NULL),
    -- Emma G presents Integral Records | https://www.rinse.fm/episodes/emma-g-presents-integral-records-08-09-2025-1700
    (1694958, 'kool', 'kool-emma-g-presents-integral-records', 'Liquid and intelligent drum and bass selected by Emma G, showcasing Integral Records releases and exclusive guest mixes.', NULL),
    -- Eksman Presents Next Hype | existing export description
    (1694959, 'kool', 'kool-eksman-presents-next-hype', 'A drum and bass showcase led by Eksman, highlighting emerging DJs, producers and talent from the scene.', NULL),
    -- Ibiza Records Show | https://www.rinse.fm/episodes/ibiza-records-show-18-12-2026-1600
    (1694960, 'kool', 'kool-ibiza-records-show', 'Classic rave sounds including old-school jungle and hardcore, showcasing the history and music of Ibiza Records.', NULL),
    -- Klute | https://www.rinse.fm/episodes/klute-14-12-2026-2300
    (1694962, 'kool', 'kool-klute', 'Drum and bass showcasing Klute''s label Commercial Suicide, including techstep and intelligent drum and bass.', NULL),
    -- Kara | existing export description
    (1694963, 'kool', 'kool-kara', 'Classic and contemporary jungle and drum and bass, blending old-school anthems, new releases, guest mixes and forthcoming tracks from labels.', NULL),
    -- Marly Marl | https://www.rinse.fm/episodes/marly-marl-16-09-2025-2100-2-2
    (1694964, 'kool', 'kool-marly-marl', 'Drum and bass mixes rooted in British dance music, spanning liquid and jungle sounds and featuring guest DJs and MCs.', NULL),
    -- Mark XTC | https://www.rinse.fm/episodes/mark-xtc-20-07-2024-1400
    (1694965, 'kool', 'kool-mark-xtc', 'Old-school jungle and drum and bass mixes from veteran DJ Mark XTC, with occasional listener requests and shout-outs.', NULL),
    -- Liquicity | existing export description
    (1694966, 'kool', 'kool-liquicity', 'Melodic and uplifting liquid drum and bass from the Liquicity label and festival community.', NULL),
    -- North Base | https://www.rinse.fm/episodes/north-base-02-12-2026-2300
    (1694968, 'kool', 'kool-north-base', 'Jungle and drum and bass mixes from the experienced North Base duo, including classic jungle, newer tracks and occasional guest DJs and MCs.', NULL),
    -- N4 Records with Pete Cannon | existing export description
    (1694969, 'kool', 'kool-n4-records-with-pete-cannon', 'Jungle and hardcore from Pete Cannon''s N4 Records, rooted in vintage hardware production and the revival of old-school rave sounds.', NULL),
    -- Millz | https://www.rinse.fm/episodes/millz-15-12-2026-0200
    (1694971, 'kool', 'kool-millz', 'Energetic jungle and drum and bass mixes spanning jump-up and wider sounds of the UK scene.', NULL),
    -- Rompa\'s Reggae Shack | existing export description
    (1694972, 'kool', 'kool-rompa-s-reggae-shack', 'A weekend warm-up with reggae, dub, dancehall, jungle, funk and disco selections from Rompa''s Reggae Shack.', NULL),
    -- Rebel Music | existing export description
    (1694973, 'kool', 'kool-rebel-music', 'Upfront, underground drum and bass from the London-based Rebel Music label and collective.', NULL),
    -- Pressure X | https://www.rinse.fm/shows/pressure-x
    (1694974, 'kool', 'kool-pressure-x', 'Jungle and drum and bass selections with an emphasis on rolling basslines and club-oriented tracks.', NULL),
    -- Planet Wax | https://www.rinse.fm/episodes/planet-wax-06-12-2026-0700
    (1694975, 'kool', 'kool-planet-wax', 'Drum and bass, jungle and hardcore, with new releases and historical selections from the Planet Wax record shop''s collections.', NULL),
    -- SL | existing export description
    (1694976, 'kool', 'kool-sl', 'Jungle selections from a DJ whose musical influences also span reggae, soul, R&B, rare groove and house.', NULL),
    -- Silva Snipa | existing export description
    (1694977, 'kool', 'kool-silva-snipa', 'Drum and bass and jungle with an emphasis on darkside and techstep sounds, including guest DJs and MCs.', NULL),
    -- Cultura zum Quadrat | existing export description
    (1694979, 'bermudafunk', 'bermudafunk-cultura-zum-quadrat', 'Informal conversations with artists from Mannheim and Heidelberg about their creative projects, accompanied by their favorite music.', NULL),
    -- Latino | existing export description
    (1694980, 'bermudafunk', 'bermudafunk-latino', 'Spanish- and German-language coverage of Latin American culture and regional community news, with salsa, merengue, bachata, bolero and tango.', NULL),
    -- Homerun | existing export description
    (1694981, 'bermudafunk', 'bermudafunk-homerun', 'A history-minded selection of DJ mixes across genres, illustrating different styles, techniques and eras of musical mixing.', NULL),
    -- Technimatic | existing export description
    (1694982, 'kool', 'kool-technimatic', 'Melodic and emotive drum and bass from the duo Technimatic, with an emphasis on the genre''s musical side.', NULL),
    -- Nachttanzfunk | existing export description
    (1694983, 'bermudafunk', 'bermudafunk-nachttanzfunk', 'Music by socially engaged artists, spanning funky cumbia, ragga, ska, punk and drum and bass, with discussion of culture and social realities.', NULL),
    -- Vita Noctis | existing export description
    (1694984, 'bermudafunk', 'bermudafunk-vita-noctis', 'Dark and alternative music including wave, deathrock, post-punk and minimal electronic sounds, with informal host commentary.', NULL),
    -- Bad News Entertainment | existing export description
    (1694985, 'bermudafunk', 'bermudafunk-bad-news-entertainment', 'A satirical media-literacy and discussion program that examines and humorously rehashes bad news.', NULL),
    -- radio bloq | existing export description
    (1694986, 'bermudafunk', 'bermudafunk-radio-bloq', 'Regional guests discuss their personal causes and projects in depth, interwoven with their music selections and a locally focused journalism perspective.', NULL),
    -- Sweetpea | https://www.rinse.fm/episodes/sweetpea-01-10-2024-1900
    (1694987, 'kool', 'kool-sweetpea', 'Jungle and drum and bass, including liquid selections and tracks that reflect Sweetpea''s influences in London''s pirate radio scene.', NULL),
    -- Alpha Centauri | existing export description
    (1694988, 'bermudafunk', 'bermudafunk-alpha-centauri', 'Contemporary Greek music, youth culture and news rarely covered in German media, fostering cultural exchange between Greece and Germany.', NULL),
    -- Radiotrinkende | existing export description
    (1694989, 'bermudafunk', 'bermudafunk-radiotrinkende', 'Five hosts improvise conversations and wide-ranging song selections on a chosen theme, with current-affairs commentary, playful audience interaction and deliberately irreverent humor.', NULL),
    -- Scampylamas Serendipity Selection | existing export description
    (1694990, 'bermudafunk', 'bermudafunk-scampylamas-serendipity-selection', 'Jamaican popular music across eras, including reggae, dancehall and ska, with spontaneous excursions outside those styles.', NULL),
    -- Ferrytales | existing export description
    (1694991, 'bermudafunk', 'bermudafunk-ferrytales', 'Sets by emerging regional DJs and producers, dancefloor-oriented sounds, local event tips and short interviews with artists.', NULL),
    -- Parallele Frequenzen | existing export description
    (1694992, 'bermudafunk', 'bermudafunk-parallele-frequenzen', 'Explorations of different countries through music, independent scenes, countercultures, social developments and the people behind the sounds.', NULL),
    -- Hörsturz | existing export description
    (1694993, 'bermudafunk', 'bermudafunk-horsturz', 'Eclectic and adventurous music ranging from shoegaze, indie and death metal to 1960s beat, psychedelia and trash music, sometimes with critical discussion of society and ideology.', NULL),
    -- Hamrah | existing export description
    (1694994, 'bermudafunk', 'bermudafunk-hamrah', 'Persian-language programming about Iranian literature, music, cultural events, family and everyday life in Iran and abroad.', NULL),
    -- Das knusprige Gold | existing export description
    (1694996, 'bermudafunk', 'bermudafunk-das-knusprige-gold', 'Themed music selections revisiting forgotten records and newer discoveries in fresh contexts.', NULL),
    -- winslow | existing export description
    (1694997, 'kool', 'kool-winslow', 'An eclectic mix covering a range of contemporary drum and bass styles.', NULL),
    -- Lost Park Radio | https://bermudafunk.org/_webcal/webcal_mediathek.php
    (1694998, 'bermudafunk', 'bermudafunk-lost-park-radio', 'A mixtape-minded exploration of the hosts'' record collections, with playful digressions into trivia and unusual topics.', NULL),
    -- Easy Killer | existing export description
    (1694999, 'bermudafunk', 'bermudafunk-easy-killer', 'Bass-heavy Jamaican offbeat sounds spanning ska, rocksteady, roots, rockers, rub-a-dub and dancehall, selected and discussed by experienced DJs and musicians.', NULL),
    -- Make Rave Not Hate | existing export description
    (1695000, 'bermudafunk', 'bermudafunk-make-rave-not-hate', 'Electronic and rave music with a positive, peace-oriented outlook and an emphasis on constructive engagement with the world.', NULL),
    -- Toposkop | existing export description
    (1695001, 'bermudafunk', 'bermudafunk-toposkop', 'Live and spontaneous selections of noisy beats, vintage catchy songs, R&B, punk, minimal wave and related sounds.', NULL),
    -- Cheval Noir | https://bermudafunk.org/fileadmin/dateien/Dokumente/Programm_bermudafunk_Fruehjahr_2016.pdf
    (1695002, 'bermudafunk', 'bermudafunk-cheval-noir', 'Atmospheric, dramatic music presented by two DJs with an imaginative, cosmic sensibility.', NULL),
    -- fuzzy_Kultur im Delta | existing export description
    (1695004, 'bermudafunk', 'bermudafunk-fuzzy-kultur-im-delta', 'Culture reporting from the Rhine-Neckar region, including local creative work, festivals, emerging and niche arts scenes and thematic features.', NULL),
    -- HÖRSPIELplatz | existing export description
    (1695005, 'bermudafunk', 'bermudafunk-horspielplatz', 'An imaginative anthology of independently produced radio dramas, including original pieces made by the station and contributions from other free radios.', NULL),
    -- grund.funk | existing export description
    (1695006, 'bermudafunk', 'bermudafunk-grund-funk', 'Extended political lectures and interviews providing background on issues such as antiracism and historical politics, with music between discussions.', NULL),
    -- Funkfeuer Mannheim | existing export description
    (1695007, 'bermudafunk', 'bermudafunk-funkfeuer-mannheim', 'A varied political and cultural magazine with event recordings, commentary, interviews and music outside current trends, highlighting stories overlooked by mainstream media.', NULL),
    -- Junk Room | existing export description
    (1695008, 'bermudafunk', 'bermudafunk-junk-room', 'Obscure songs and forgotten artists from a diverse record collection, with commentary and occasional thematic sets.', NULL),
    -- Beat On The Brat | existing export description
    (1695009, 'bermudafunk', 'bermudafunk-beat-on-the-brat', 'Spontaneous, humorous music and discussion featuring unexpected guests, local personalities, activists, musicians and lively debates.', NULL),
    -- Chasin That Neon Rainbow | existing export description
    (1695010, 'bermudafunk', 'bermudafunk-chasin-that-neon-rainbow', 'Modern country music blending traditional country sounds with rock and pop influences.', NULL),
    -- Pflanzen, Menschen und andere Tiere | existing export description
    (1695011, 'bermudafunk', 'bermudafunk-pflanzen-menschen-und-andere-tiere', 'Experimental sound and reflective radio art exploring rhythms, plants, people, animals, identity and boundaries.', NULL),
    -- Trex | existing export description
    (1695012, 'kool', 'kool-trex', 'Upfront underground drum and bass, featuring new productions and exclusive tracks from Trex and his Trust Audio label.', NULL),
    -- Rollercoaster.Radio | existing export description
    (1695013, 'bermudafunk', 'bermudafunk-rollercoaster-radio', 'New releases and classic indie, alternative, Britpop and indie-electro, with news, event tips and spontaneous DJ sets.', NULL),
    -- Music Matters | existing export description
    (1695014, 'bermudafunk', 'bermudafunk-music-matters', 'Rock, pop and other musical discoveries selected by an English presenter living in Germany, with informative commentary.', NULL),
    -- Leonardo | existing export description
    (1695015, 'bermudafunk', 'bermudafunk-leonardo', 'Accessible conversations about environmental and scientific topics, including climate, geology, physics and space, interspersed with jazz and New Age music.', NULL),
    -- RAD! | existing export description
    (1695016, 'bermudafunk', 'bermudafunk-rad', 'An eclectic mix of old and new music crossing genres, melody and noise, with occasional interviews, literary material and themed selections.', NULL),
    -- contra.funk | existing export description
    (1695017, 'bermudafunk', 'bermudafunk-contra-funk', 'Leftist and antifascist reporting on activism, self-management, antiracism and related political topics, with punk, hardcore, ska and hip-hop.', NULL),
    -- bermuda.music special | existing export description
    (1695018, 'bermudafunk', 'bermudafunk-bermuda-music-special', 'Rotating themed music specials curated by members of the station''s music department.', NULL),
    -- Wir sind wer wir waren | existing export description
    (1695019, 'bermudafunk', 'bermudafunk-wir-sind-wer-wir-waren', 'A developmental psychology program exploring human life stages from pregnancy to death, with music accompanying the discussions.', NULL),
    -- Young Head | https://www.rinse.fm/episodes/young-head-06-12-2026-1200
    (1695020, 'kool', 'kool-young-head', 'Jungle and drum and bass mixes that also explore the smoother, melodic sounds of liquid drum and bass.', NULL),
    -- Hochenedels People Talk | existing export description
    (1695021, 'bermudafunk', 'bermudafunk-hochenedels-people-talk', 'Interviews with people from music, art, culture and society about their lives, creative work, stories, dreams and ambitions.', NULL),
    -- lokal.global | existing export description
    (1695022, 'bermudafunk', 'bermudafunk-lokal-global', 'A socio-political magazine exploring the relationship between events in Mannheim, Rhine-Neckar and the wider world.', NULL),
    -- Yanneck | existing export description
    (1695023, 'kool', 'kool-yanneck', 'Selections across the drum and bass spectrum, with Yanneck bringing his perspective as a Beatport curator.', NULL),
    -- 3/klang | existing export description
    (1695024, 'bermudafunk', 'bermudafunk-3-klang', 'Three alternating music formats: artist profiles, instrumental rock and pop, and programs devoted entirely to women musicians.', NULL),
    -- Einfach reden | existing export description
    (1695025, 'bermudafunk', 'bermudafunk-einfach-reden', 'Open-access community radio featuring music and discussions produced by participants from the station''s low-barrier radio workshops.', NULL),
    -- radio.feuerwache | existing export description
    (1695026, 'bermudafunk', 'bermudafunk-radio-feuerwache', 'A preview of music, literature, clubs, art and theatre events at the Alte Feuerwache cultural venue, accompanied by musical selections.', NULL),
    -- Espejos Rotos | existing export description
    (1695027, 'bermudafunk', 'bermudafunk-espejos-rotos', 'Personal and political reflections on identity, focusing on class, capitalism, postcolonialism, nationality, gender, feminism, queer theory and sex work.', NULL),
    -- Records Revisited | existing export description
    (1695028, 'bermudafunk', 'bermudafunk-records-revisited', 'A look back at forgotten popular music, chiefly from US and UK charts of the 1940s to 1980s, with historical anecdotes, artist tributes and comparisons of cover versions.', NULL),
    -- Jazzology | existing export description
    (1695029, 'bermudafunk', 'bermudafunk-jazzology', 'Jazz from across eras and styles, including unusual and non-mainstream recordings, emerging releases, guests, live performances and regional jazz events, with excursions into other genres.', NULL),
    -- radio.aufschnitt | existing export description
    (1695030, 'bermudafunk', 'bermudafunk-radio-aufschnitt', 'Humorous and spontaneous DJ commentary with a diverse selection of songs linked by an imaginative theme in each episode.', NULL),
    -- Das Buch | existing export description
    (1695031, 'bermudafunk', 'bermudafunk-das-buch', 'Literary news, books, authors and events from the Rhine-Neckar metropolitan region, with themed or seasonal music.', NULL),
    -- FunkyStylzz | existing export description
    (1695032, 'bermudafunk', 'bermudafunk-funkystylzz', 'US trap and rap in bass-heavy DJ mixes, featuring distorted low frequencies and tempos suited to relaxing or head-nodding.', NULL),
    -- Operating Tracks On Air | existing export description
    (1695033, 'bermudafunk', 'bermudafunk-operating-tracks-on-air', 'Electronic dance music rooted in the dark alternative scene, spanning EBM, electro, electroclash, industrial, techno, IDM and electronica.', NULL),
    -- Glottal Stop | existing export description
    (1695035, 'bermudafunk', 'bermudafunk-glottal-stop', 'Feminist perspectives on social, political and cultural issues, centering underrepresented voices and experiences.', NULL),
    -- Rund um die Beatles | existing export description
    (1695036, 'bermudafunk', 'bermudafunk-rund-um-die-beatles', 'Lesser-known Beatles recordings, imaginative cover versions and anecdotes about the songs.', NULL),
    -- Soulvent Records | existing export description
    (1695037, 'kool', 'kool-soulvent-records', 'Drum and bass from established artists and newer producers associated with Soulvent Records.', NULL),
    -- Switch – Für immer Punk | existing export description
    (1695038, 'bermudafunk', 'bermudafunk-switch-fur-immer-punk', 'Personal reflections on life, emotions and the meaning of punk, with spontaneous live discussion and music across genres, sometimes in English or Turkish.', NULL),
    -- Soul In Motion Records | https://www.rinse.fm/episodes/soul-in-motion-records-03-12-2026-2100
    (1695039, 'kool', 'kool-soul-in-motion-records', 'Drum and bass and jungle with guest DJ mixes, liquid selections and experimental sounds.', NULL),
    -- international.noise | existing export description
    (1695040, 'bermudafunk', 'bermudafunk-international-noise', 'Punk rock, dub, Afrobeat and other music from around the world, with an anything-goes approach.', NULL),
    -- SABRINA | existing export description
    (1695041, 'kool', 'kool-sabrina', 'Drum and bass and jungle selections that bring older records together with newer tracks.', NULL),
    -- Akwaaba FM | existing export description
    (1695042, 'bermudafunk', 'bermudafunk-akwaaba-fm', 'African community news, interviews, music and interactive programming in English and Akan, connecting people in the German diaspora with their countries of origin.', NULL),
    -- OS:MAN | existing export description
    (1695043, 'kool', 'kool-os-man', 'Hard, fast-paced bass music with an emphasis on breakbeats.', NULL),
    -- Metalheadz | existing export description
    (1695044, 'kool', 'kool-metalheadz', 'Drum and bass from the influential Metalheadz label and its wider artist community.', NULL),
    -- MC Det | existing export description
    (1695046, 'kool', 'kool-mc-det', 'Jungle and drum and bass presented by veteran MC Det, rooted in the UK rave and sound system tradition.', NULL),
    -- Kool: Live From The Studio | existing export description
    (1695047, 'kool', 'kool-kool-live-from-the-studio', 'Live studio DJ sets from Kool FM''s video session series.', NULL),
    -- Jamie G presents the United Colours Of Jungle Show | https://www.rinse.fm/episodes/jamie-g-presents-the-united-colours-of-jungle-show-08-12-2026-1700
    (1695048, 'kool', 'kool-jamie-g-presents-the-united-colours-of-jungle-show', 'Hardcore, jungle and drum and bass with Jamie G, exploring the closely connected UK breakbeat styles.', NULL),
    -- Gino | existing export description
    (1695049, 'kool', 'kool-gino', 'High-energy jump-up drum and bass featuring dancefloor selections and exclusive dubplates.', NULL),
    -- Daddy Nature | existing export description
    (1695052, 'kool', 'kool-daddy-nature', 'Reggae, dub, dancehall, 140 BPM bass music, jungle and drum and bass with Daddy Nature.', NULL),
    -- blkout. | existing export description
    (1695053, 'kool', 'kool-blkout', 'Hard-hitting bass music from a producer whose background as a vocalist and guitarist also brings rock influences to the mix.', NULL),
    -- Dimestore Radio Theater with Austin Rich | existing export description
    (1695121, 'wfmu', 'wfmu-dimestore-radio-theater-with-austin-rich', 'Vintage radio drama featuring pulp-fiction adventures, mysteries, noir, romance and science fiction.', NULL),
    -- Veni, Vidi, Vinyl with DJ Roman Angelos | existing export description
    (1695122, 'wfmu', 'wfmu-veni-vidi-vinyl-with-dj-roman-angelos', 'A Brooklyn-based celebration of Italian beat, garage, film music and other vintage discoveries.', NULL),
    -- Mid-Valley Mutations with Austin Rich | existing export description
    (1695124, 'wfmu', 'wfmu-mid-valley-mutations-with-austin-rich', 'Adventurous audio collages, experimental music and sound essays, with occasional interviews and live performances.', NULL),
    -- Vortex of Chaos with Bill Zebub | https://www.wfmu.org/playlists/shows/171680 | https://www.wfmu.org/playlists/shows/96244
    (1695125, 'wfmu', 'wfmu-vortex-of-chaos-with-bill-zebub', 'A dark, heavy music selection taking in classic and extreme metal, including death metal and doom.', NULL),
    -- The Cool Blue Flame with Little Danny | existing export description
    (1695126, 'wfmu', 'wfmu-the-cool-blue-flame-with-little-danny', 'Atmospheric postwar sounds across modern jazz, vintage pop, Latin rhythms, surf, soundtracks, blues, soul and experimental electronics.', NULL),
    -- Double-Dip Recess with Roger | existing export description
    (1695127, 'wfmu', 'wfmu-double-dip-recess-with-roger', 'Playful music for children, including novelty tunes and lively songs from a variety of styles.', NULL),
    -- Sydney | https://www.wfmu.org/playlists/shows/171665
    (1695129, 'wfmu', 'wfmu-sydney', 'An exploratory mix of independent and underground music, including garage, alternative rock and new and archival recordings.', NULL),
    -- The Cherry Blossom Clinic with Terre T | existing export description
    (1695130, 'wfmu', 'wfmu-the-cherry-blossom-clinic-with-terre-t', 'Energetic underground music spanning punk, garage, new wave, psychedelia, glam, soul, funk and power pop, often with live bands.', NULL),
    -- Transpacific Sound Paradise with Rob Weisberg | existing export description
    (1695131, 'wfmu', 'wfmu-transpacific-sound-paradise-with-rob-weisberg', 'An international music selection exploring popular and lesser-known sounds from around the world.', NULL),
    -- Three Chord Monte with Joe Belock | https://wfmu.org/playlists/TM | https://www.wfmu.org/special.php/TM
    (1695132, 'wfmu', 'wfmu-three-chord-monte-with-joe-belock', 'An eclectic independent music show with rock, pop and soul selections, and regular live performances by visiting artists.', NULL),
    -- Testify! with Larry Grogan | existing export description
    (1695134, 'wfmu', 'wfmu-testify-with-larry-grogan', 'A crate-digging exploration of connections among rock, soul, funk, pop, garage, folk, jazz and soundtracks from the late 1950s through early 1970s.', NULL),
    -- Techtonic with Mark Hurst | https://techtonic.fm/
    (1695135, 'wfmu', 'wfmu-techtonic-with-mark-hurst', 'Conversations about technology, society and the digital future, exploring alternatives to the dominance of major technology companies.', 'https://techtonic.fm/'),
    -- Tony Coulter | https://www.wfmu.org/playlists/shows/50067
    (1695136, 'wfmu', 'wfmu-tony-coulter', 'Unconventional music selections drawing on obscure independent and experimental recordings.', NULL),
    -- Todd-o-phonic Todd | https://www.wfmu.org/playlists/TA
    (1695137, 'wfmu', 'wfmu-todd-o-phonic-todd', 'A party-like music show with rock and soul selections, live musical guests and conversation.', NULL),
    -- Forbidden Zone / PoGo•a•GoGo with Herb | https://www.wfmu.org/playlists/shows/157487
    (1695138, 'wfmu', 'wfmu-forbidden-zone-pogo-a-gogo-with-herb', 'An offbeat, anything-goes mix of music, guest DJs and themed selections that can range across rock, country and metal.', NULL),
    -- A Brief History of WFMU | existing export description
    (1695140, 'wfmu', 'wfmu-a-brief-history-of-wfmu', 'Archival WFMU broadcasts featuring unusual, forgotten and previously unrepeated moments from the station''s history.', NULL),
    -- What Have You with Kitschy Mama | existing export description
    (1695142, 'wfmu', 'wfmu-what-have-you-with-kitschy-mama', 'An irreverent assortment of unusual records, noise, oddities and occasional conventional songs.', NULL),
    -- The Whig Out with Richard Whig | existing export description
    (1695143, 'wfmu', 'wfmu-the-whig-out-with-richard-whig', 'A high-energy garage rock show dedicated to wild, raw sounds.', NULL),
    -- Wound Liquor with Olleh | https://wfmu.org/playlists/shows/160185
    (1695144, 'wfmu', 'wfmu-wound-liquor-with-olleh', 'An eccentric, conversational freeform show with unusual records, international folk and experimental music.', NULL),
    -- Some Weird Sin with Hysterica | existing export description
    (1695145, 'wfmu', 'wfmu-some-weird-sin-with-hysterica', 'Fast, loud rock and roll, hardcore and punk, with both contemporary and classic underground releases.', NULL),
    -- Wake with Clay Pigeon | https://wfmu.org/playlists/shows/167912
    (1695147, 'wfmu', 'wfmu-wake-with-clay-pigeon', 'An energetic morning mix combining wide-ranging music, humorous spoken segments and listener messages.', NULL),
    -- Tastefully Yours with DJ Roman Angelos | existing export description
    (1695148, 'wfmu', 'wfmu-tastefully-yours-with-dj-roman-angelos', 'A globe-spanning mix of instrumental and groove-oriented music, including Brazilian records, Italian soundtracks and Japanese funk.', NULL),
    -- Take Another Hit with Scott from Boston | existing export description
    (1695150, 'wfmu', 'wfmu-take-another-hit-with-scott-from-boston', 'A varied freeform music programme mixing new and old recordings across styles.', NULL),
    -- Scott Williams | https://db.wfmu.org/playlists/shows/171582 | https://wfmu.org/playlists/shows/48833
    (1695151, 'wfmu', 'wfmu-scott-williams', 'An eclectic freeform selection of underground, independent and experimental music, often featuring alternative rock, punk and unusual recordings.', NULL),
    -- Downtown Soulville with Mr. Fine Wine | existing export description
    (1695152, 'wfmu', 'wfmu-downtown-soulville-with-mr-fine-wine', 'A vinyl soul programme featuring an hour of 45 rpm singles, with an explicitly anti-racist stance.', NULL),
    -- A Rough Mix with Steinski | https://gopher.wfmu.org/playlists/shows/171364
    (1695153, 'wfmu', 'wfmu-a-rough-mix-with-steinski', 'A broad, eclectic record mix including jazz, soul, blues, spoken word and other unusual selections.', NULL),
    -- Well Dressed Fancy Dandies with Ken and Andy | existing export description
    (1695155, 'wfmu', 'wfmu-well-dressed-fancy-dandies-with-ken-and-andy', 'Irreverent comedy and stunt radio from Ken and Andy, built around deliberately absurd concepts and provocative topics.', NULL),
    -- Retro Obscuro with Kitschy Mama | existing export description
    (1695157, 'wfmu', 'wfmu-retro-obscuro-with-kitschy-mama', 'Obscure oldies and forgotten songs from the 1950s and 1960s.', NULL),
    -- Rock and Roller Derby with Suzy Hotrod | existing export description
    (1695158, 'wfmu', 'wfmu-rock-and-roller-derby-with-suzy-hotrod', 'A lively mix of punk, rock and roll and beat-driven music with a roller-derby spirit.', NULL),
    -- Radio Row | existing export description
    (1695159, 'wfmu', 'wfmu-radio-row', 'Rotating guest DJs present their own one-hour freeform music programmes, with the style changing each week.', NULL),
    -- Rotations | existing export description
    (1695161, 'wfmu', 'wfmu-rotations', 'Rotating DJs share vinyl discoveries ranging from garage, freakbeat and psychedelia to soul, pop and unusual worldwide covers.', NULL),
    -- Polyglot with Jesse Dorris | https://wfmu.org/archiveplayer/?archive=299054&show=171654
    (1695162, 'wfmu', 'wfmu-polyglot-with-jesse-dorris', 'Eclectic electronic and international sounds, mixing club tracks, unusual beats, experimental textures and pop.', NULL),
    -- Big Planet Noise with Bob Irwin and Gina Bacon | existing export description
    (1695163, 'wfmu', 'wfmu-big-planet-noise-with-bob-irwin-and-gina-bacon', 'A sociable record-collecting programme, with Bob Irwin and Gina Bacon sharing selections, stories and the background behind the records.', NULL),
    -- Push Button Heaven with Jody Peyote | existing export description
    (1695165, 'wfmu', 'wfmu-push-button-heaven-with-jody-peyote', 'A playful and experimental freeform set of psychedelic pop, no wave and unusual sound effects.', NULL),
    -- Observations of Deviance with David Mittleman | existing export description
    (1695166, 'wfmu', 'wfmu-observations-of-deviance-with-david-mittleman', 'Adventurous vinyl-based global music, emphasizing spiritual jazz, free improvisation, experimental electronics and psychedelic funk.', NULL),
    -- Out Here in the Field with Amanda | existing export description
    (1695167, 'wfmu', 'wfmu-out-here-in-the-field-with-amanda', 'An exploration of environmental recordings, sound effects, and natural and synthesized sounds, sometimes incorporating music.', NULL),
    -- The Otherworld with MHLee | existing export description
    (1695168, 'wfmu', 'wfmu-the-otherworld-with-mhlee', 'Dreamy fantasy-inspired music including dungeon synth, acid folk and neofolk, with a focus on independent projects.', NULL),
    -- Bubblegum OD with Becky Ebenkamp | existing export description
    (1695170, 'wfmu', 'wfmu-bubblegum-od-with-becky-ebenkamp', 'Candy-coated bubblegum, cartoon rock and playful vintage pop, including songs with slyly suggestive lyrics.', NULL),
    -- Norflax Oxdun Sidetower with Nick The Bard | https://wfmu.org/archiveplayer/?archive=298561&show=171301
    (1695172, 'wfmu', 'wfmu-norflax-oxdun-sidetower-with-nick-the-bard', 'A quirky pop-culture collage mixing obscure music, goth and post-punk, and vintage media oddities.', NULL),
    -- 100% Whatever with Mary Wing | existing export description
    (1695173, 'wfmu', 'wfmu-100-whatever-with-mary-wing', 'A freeform mix of instrumental music, spoken word and combinations of sound and speech.', NULL),
    -- Serious Moonlight Sonatas with Carol | https://wfmu.org/archiveplayer/?archive=298907&show=171540
    (1695175, 'wfmu', 'wfmu-serious-moonlight-sonatas-with-carol', 'An atmospheric, eclectic journey spanning classical music, film scores, experimental electronics, world music and soul.', NULL),
    -- Magic Records with CalZone! | existing export description
    (1695176, 'wfmu', 'wfmu-magic-records-with-calzone', 'A personal, wide-ranging selection played directly from physical recordings, with an emphasis on unexpected musical combinations.', NULL),
    -- Mona | existing export description
    (1695178, 'wfmu', 'wfmu-mona', 'A dance-oriented mix of synthpop, darkwave, disco, post-punk, industrial, goth, shoegaze, soul and queer club classics.', NULL),
    -- The Long Way Home with Kris Holmes | existing export description
    (1695180, 'wfmu', 'wfmu-the-long-way-home-with-kris-holmes', 'Vintage soul, funk and R&B drawn from Kris Holmes''s extensive collection of 45 rpm records.', NULL),
    -- My Life As A Mixtape with Billy Jam | existing export description
    (1695240, 'wfmu', 'wfmu-my-life-as-a-mixtape-with-billy-jam', 'A bass-forward freeform mix rooted in hip-hop but ranging through funk, reggae, punk, electronic, Afrobeat, blues and experimental music, with occasional live sets and interviews.', NULL),
    -- Tiger Tea with Kat | existing export description
    (1695241, 'wfmu', 'wfmu-tiger-tea-with-kat', 'Curious nighttime soundscapes combining beats, drones, found sounds, electronic noises and melodies.', NULL),
    -- The Radio Is Broken with Rich In Washington | existing export description
    (1695242, 'wfmu', 'wfmu-the-radio-is-broken-with-rich-in-washington', 'Experimental radio exploring unusual cultural sounds, audio collage and offbeat music, with occasional conventional tracks.', NULL),
    -- Ken | https://www.wfmu.org/playlists/shows/171619
    (1695244, 'wfmu', 'wfmu-ken', 'A freeform music show juxtaposing tranquil recordings with loud, intense sounds.', NULL),
    -- Ranking Full Stop with Mike Sin | existing export description
    (1695245, 'wfmu', 'wfmu-ranking-full-stop-with-mike-sin', 'Jamaican ska, rocksteady and vintage reggae alongside soul and rhythm and blues.', NULL),
    -- Jessica | https://www.wfmu.org/playlists/shows/153070
    (1695246, 'wfmu', 'wfmu-jessica', 'A relaxed freeform music mix for unhurried listening.', NULL),
    -- Jim Price | existing export description
    (1695248, 'wfmu', 'wfmu-jim-price', 'A rock music show with an especially strong focus on Jethro Tull.', NULL),
    -- The Frow Show with Jesse Jarnow | existing export description
    (1695249, 'wfmu', 'wfmu-the-frow-show-with-jesse-jarnow', 'An adventurous mix of psychedelia, folk, vintage pop, experimental sound collage and unusual instrumental music.', NULL),
    -- JA In The AM with John Allen | existing export description
    (1695251, 'wfmu', 'wfmu-ja-in-the-am-with-john-allen', 'A wide-ranging freeform mix spanning overlooked early-1970s music, folk, free jazz, noise, dub reggae and punk.', NULL),
    -- Jamie | https://db.wfmu.org/playlists/shows/171671
    (1695252, 'wfmu', 'wfmu-jamie', 'A dreamy freeform mix including indie rock, shoegaze and electronic pop, with a seasonal and atmospheric sensibility.', NULL),
    -- Jukejoint Gold with MHLee | existing export description
    (1695254, 'wfmu', 'wfmu-jukejoint-gold-with-mhlee', 'A celebration of Black American juke-joint music, featuring boogie-woogie, jump blues and early rock and roll.', NULL),
    -- Inflatable Squirrel Carcass with Rich Hazelton | https://wfmu.org/archiveplayer/?archive=110396&show=13657
    (1695255, 'wfmu', 'wfmu-inflatable-squirrel-carcass-with-rich-hazelton', 'An offbeat underground music programme with a freeform sensibility.', NULL),
    -- Irwin Chusid | https://www.wfmu.org/Playlists/Irwin/staticindex.html
    (1695256, 'wfmu', 'wfmu-irwin-chusid', 'An eclectic freeform music programme that brings together varied recordings without a fixed genre.', NULL),
    -- The Human Record with Carol Gimbel | existing export description
    (1695258, 'wfmu', 'wfmu-the-human-record-with-carol-gimbel', 'A reflective exploration of classical music as a way of preserving and reconnecting cultural memory, histories and human stories.', NULL),
    -- The Hour of Crap with Don-O | https://wfmu.org/playlists/shows/135543
    (1695259, 'wfmu', 'wfmu-the-hour-of-crap-with-don-o', 'An irreverent radio show dedicated to musical oddities and offbeat recordings.', NULL),
    -- It\'s Complicated with Dave Mandl | existing export description
    (1695261, 'wfmu', 'wfmu-it-s-complicated-with-dave-mandl', 'Progressive rock and music that shares its exploratory approach.', NULL),
    -- Someday Matinee with Gina Bacon | existing export description
    (1695262, 'wfmu', 'wfmu-someday-matinee-with-gina-bacon', 'Americana and independent music from Nashville, with live performances, interviews and small-label or home-recorded discoveries.', NULL),
    -- Showy McShowface with Jim the Poet | existing export description
    (1695264, 'wfmu', 'wfmu-showy-mcshowface-with-jim-the-poet', 'An experimental overnight radio experience featuring long-form audio pieces, strange sounds and immersive installations.', NULL),
    -- Fool\'s Paradise with Rex | existing export description
    (1695266, 'wfmu', 'wfmu-fool-s-paradise-with-rex', 'Vintage rock and roll rarities on 45 rpm singles, emphasizing overlooked and delightfully kitschy records from the 1950s and 1960s.', NULL),
    -- The Evan \"Funk\" Davies Show | existing export description
    (1695268, 'wfmu', 'wfmu-the-evan-funk-davies-show', 'A rock and pop show revisiting 1970s music, including forgotten rockers, disco and power pop, while featuring new releases and occasional live bands.', NULL),
    -- India\'s Show | existing export description
    (1695269, 'wfmu', 'wfmu-india-s-show', 'An open-ended freeform music show in which field recordings connect diverse musical selections.', NULL),
    -- Give The Drummer Some with Doug Schulkind | existing export description
    (1695271, 'wfmu', 'wfmu-give-the-drummer-some-with-doug-schulkind', 'A playful, globally minded freeform mix of unusual records and adventurous sounds spanning jazz, folk and regional musical traditions.', NULL),
    -- Daniel Blumin | existing export description
    (1695272, 'wfmu', 'wfmu-daniel-blumin', 'An eccentric international mix of twang, dub, rock, noise, electronic rhythms and unusual sound recordings.', NULL),
    -- dB\'s Analog Lounge | existing export description
    (1695273, 'wfmu', 'wfmu-db-s-analog-lounge', 'A vinyl-heavy freeform mix balancing new releases, classic recordings and musical oddities.', NULL),
    -- Come to the Sunshine with Andrew Sandoval | existing export description
    (1695274, 'wfmu', 'wfmu-come-to-the-sunshine-with-andrew-sandoval', 'Obscure 1960s pop discoveries, including beat, psychedelia, folk rock, garage, soft pop and baroque pop, often played in mono.', NULL),
    -- Currents with Brian D | existing export description
    (1695275, 'wfmu', 'wfmu-currents-with-brian-d', 'Music selections inspired by everyday life and current events.', NULL),
    -- Sinner\'s Crossroads with Kevin Nutt | existing export description
    (1695276, 'wfmu', 'wfmu-sinner-s-crossroads-with-kevin-nutt', 'Vintage gospel and preaching drawn from commercial singles, private pressings, congregation tapes, field recordings and radio broadcasts.', NULL),
    -- Feelings with Michele with One \"L\" | https://www.wfmu.org/playlists/shows/171609
    (1695277, 'wfmu', 'wfmu-feelings-with-michele-with-one-l', 'An emotionally themed freeform selection, mixing indie, psychedelic and alternative rock with country and folk music.', NULL),
    -- Busy Doing Nothing with Charlie | https://www.wfmu.org/playlists/shows/141446
    (1695278, 'wfmu', 'wfmu-busy-doing-nothing-with-charlie', 'A humorous sweep through recorded music history, from pop and jazz to film soundtracks and kitschy obscurities.', NULL),
    -- Combos Akimbo with Snayle | existing export description
    (1695279, 'wfmu', 'wfmu-combos-akimbo-with-snayle', 'A lively variety of boogaloo, Latin soul, garage, psychedelic music, power pop and other upbeat curiosities.', NULL),
    -- Secret Canine Agents with DJ Perro Caliente | existing export description
    (1695280, 'wfmu', 'wfmu-secret-canine-agents-with-dj-perro-caliente', 'A Spanish-language and Latin American music exploration, ranging from house and pop to shoegaze, hardcore and new wave.', NULL),
    -- Bill Zurat | existing export description
    (1695281, 'wfmu', 'wfmu-bill-zurat', 'Offbeat pop, lo-fi and bedroom recordings, country, quirky vocals, analog electronics and experimental interruptions.', NULL),
    -- Beachcomber\'s Buffet with Arlo | https://www.wfmu.org/playlists/BU
    (1695282, 'wfmu', 'wfmu-beachcomber-s-buffet-with-arlo', 'A relaxed, eclectic freeform selection for daydreaming and drifting through diverse sounds.', NULL),
    -- Bob Brainen | existing export description
    (1695283, 'wfmu', 'wfmu-bob-brainen', 'An exploratory freeform music programme with themed selections, including Sun Ra and other unusual sounds.', NULL),
    -- Business Drunk Radio with Johnny St. Booze | https://gopher.wfmu.org/playlists/shows/171633
    (1695284, 'wfmu', 'wfmu-business-drunk-radio-with-johnny-st-booze', 'A tongue-in-cheek corporate-office-themed music show featuring indie rock, alternative rock and glam-inflected selections.', NULL),
    -- Ask Alan | existing export description
    (1695285, 'wfmu', 'wfmu-ask-alan', 'A comedic call-in show offering deliberately unqualified advice about listeners'' everyday concerns and inviting reports on the results.', NULL),
    -- Samantha | https://www.wfmu.org/playlists/shows/171565
    (1695286, 'wfmu', 'wfmu-samantha', 'An adventurous freeform music mix with occasional live performances, including experimental improvisation and noise.', NULL),
    -- Audio Moisture with BC Sterrett | existing export description
    (1695287, 'wfmu', 'wfmu-audio-moisture-with-bc-sterrett', 'Sound art and experimental audio spanning field recordings, ambient music, minimalism, drone, new classical, electronic music and musique concrète.', NULL),
    -- Aromatic Arboretum with Jay S. | https://wfmu.org/archiveplayer/?archive=299070&show=171443
    (1695288, 'wfmu', 'wfmu-aromatic-arboretum-with-jay-s', 'A melodic, nostalgic mix of overlooked pop, rock and oldies that might have been hits, along with forgotten favourites.', NULL),
    -- Old Codger with Courtney T. Edison | existing export description
    (1695290, 'wfmu', 'wfmu-old-codger-with-courtney-t-edison', 'Vintage recordings played from 78 rpm discs.', NULL),
    -- Burn It Down! with Nate K. | existing export description
    (1695291, 'wfmu', 'wfmu-burn-it-down-with-nate-k', 'An energetic, rebellious mixture of punk, power pop, soul, girl groups, bubblegum, acid rock and outsider sounds, with live bands.', NULL),
    -- New Flanland with Flannery | existing export description
    (1695292, 'wfmu', 'wfmu-new-flanland-with-flannery', 'A spacey eclectic mix of girl groups, unusual female artists, international pop, early electronics and dub reggae.', NULL),
    -- Nervous Boogie with Richard J. | existing export description
    (1695294, 'wfmu', 'wfmu-nervous-boogie-with-richard-j', 'An all-vinyl oldies programme that moves between danceable records, emotional songs and less predictable vintage selections.', NULL),
    -- Bob Barth\'s One Night Stand | existing export description
    (1695295, 'wfmu', 'wfmu-bob-barth-s-one-night-stand', 'A late-night talk and variety show featuring interviews with musicians, actors, writers, comedians and other entertainment guests, mixed with music and witty conversation.', NULL),
    -- Music Of Mind Control with Micah | existing export description
    (1695297, 'wfmu', 'wfmu-music-of-mind-control-with-micah', 'An exploration of recordings made by religious movements, cults and spiritually inspired artists, with an emphasis on their unusual musical output.', NULL),
    -- Music To Spazz By with Dave the Spazz | existing export description
    (1695298, 'wfmu', 'wfmu-music-to-spazz-by-with-dave-the-spazz', 'Loud, wild and energetic rock and roll.', NULL),
    -- Mr. Moistache\'s Menagerie | existing export description
    (1695301, 'wfmu', 'wfmu-mr-moistache-s-menagerie', 'A surreal, science-fiction-inspired freeform mix with psychedelic and genre-crossing sounds.', NULL),
    -- Mahogany with Bailey | existing export description
    (1695302, 'wfmu', 'wfmu-mahogany-with-bailey', 'An exploration of the music and diverse artistic expression of Black and brown artists across time.', NULL),
    -- Musical Dose with medson | existing export description
    (1695303, 'wfmu', 'wfmu-musical-dose-with-medson', 'A lively mix of garage rock, heavy psychedelia, rockabilly, psychobilly, glam and guitar-driven rock and roll.', NULL),
    -- Dance to the Radio with Jamie Jazz | existing export description
    (1695305, 'wfmu', 'wfmu-dance-to-the-radio-with-jamie-jazz', 'An upbeat, danceable mix of garage, glam rock, punk and power pop.', NULL),
    -- Wreck Your Own Adventure with Wendy del Formaggio | existing export description
    (1695307, 'wfmu', 'wfmu-wreck-your-own-adventure-with-wendy-del-formaggio', 'An informal, humorous freeform show mixing varied music with spontaneous monologues and unconventional transitions.', NULL),
    -- Weekly World Blues with Matt Fiveash | existing export description
    (1695308, 'wfmu', 'wfmu-weekly-world-blues-with-matt-fiveash', 'A lively, blues-focused programme exploring the genre beyond conventional radio selections.', NULL),
    -- Wired Up! | existing export description
    (1695313, 'wfmu', 'wfmu-wired-up', 'An energetic vinyl party of obscure 1970s glam rock and bubblegum pop, with teen pop, yé-yé and related styles.', NULL),
    -- Where The Action Is with Dr. Jeff | existing export description
    (1695314, 'wfmu', 'wfmu-where-the-action-is-with-dr-jeff', 'An upbeat mix spanning Northern soul, Motown, power pop, indie, garage and lounge music across decades.', NULL),
    -- The Wiggle Room | existing export description
    (1695315, 'wfmu', 'wfmu-the-wiggle-room', 'Rotating hosts explore experimental tape and turntable manipulation, vintage radio broadcasts, film-related curiosities and eclectic sounds.', NULL),
    -- We\'re Outta Sight!!! with Stu | existing export description
    (1695316, 'wfmu', 'wfmu-we-re-outta-sight-with-stu', 'A groove-driven selection of garage, beat, folk, punk, mod, pop and psychedelic music, mixing favourites with rarities.', NULL),
    -- Beneath The Underground with John Pietaro and Laurie Towers | existing export description
    (1695321, 'wfmu', 'wfmu-beneath-the-underground-with-john-pietaro-and-laurie-towers', 'An exploration of New York''s downtown underground arts scene, ranging from post-punk and punk jazz to radical artistic traditions.', NULL),
    -- \"21\" Lounge with Don Fleming | existing export description
    (1695325, 'wfmu', 'wfmu-21-lounge-with-don-fleming', 'Obscure private-press lounge recordings featuring unusual entertainers, one-man bands, family ensembles, electric organs and distinctive singers.', NULL),
    -- Mistress of A Thousand Moods with Mistress Jessie | https://www.wfmu.org/playlists/shows/171490
    (1695335, 'wfmu', 'wfmu-mistress-of-a-thousand-moods-with-mistress-jessie', 'A record-discovery programme exploring changing moods through obscure rock and pop, including vintage 1970s releases.', NULL),
    -- Surface Noise with Joe McGasko | https://wfmu.org/playlists/shows/135443
    (1695339, 'wfmu', 'wfmu-surface-noise-with-joe-mcgasko', 'A varied freeform mix with electronic and instrumental sounds, new releases and a recurring set of randomly selected 45 rpm singles.', NULL),
    -- Michael Shelley | existing export description
    (1695340, 'wfmu', 'wfmu-michael-shelley', 'An expansive pop-music show featuring a range of styles and interviews with musicians and songwriters.', NULL),
    -- Shake Some Action with Alex Kish | existing export description
    (1695342, 'wfmu', 'wfmu-shake-some-action-with-alex-kish', 'A high-energy international mix of garage rock, power pop, punk, psychedelic rock and glam from past and present.', NULL),
    -- Shakin\' Street with Joe Belock | existing export description
    (1695343, 'wfmu', 'wfmu-shakin-street-with-joe-belock', 'A rock-and-soul road trip through familiar favourites and forgotten recordings, with an emphasis on energetic sounds.', NULL),
    -- Ridgewood Radio with David Weinstein | existing export description
    (1695346, 'wfmu', 'wfmu-ridgewood-radio-with-david-weinstein', 'Adventurous live music and experimental concert recordings from New York City venues, including restored archival tapes.', NULL),
    -- Radio TroUBle | existing export description
    (1695347, 'wfmu', 'wfmu-radio-trouble', 'An experimental sound-art programme exploring the confusion produced by ambiguous and unidentifiable sounds.', NULL),
    -- Bodega Pop with Gary Sullivan | existing export description
    (1695352, 'wfmu', 'wfmu-bodega-pop-with-gary-sullivan', 'Global music from cassettes and CDs found in immigrant-run shops, along with field recordings, sonic collages and internet discoveries.', NULL),
    -- The Perfumed Garden with Zoe Lynn! | existing export description
    (1695353, 'wfmu', 'wfmu-the-perfumed-garden-with-zoe-lynn', 'A colourful psychedelic mix of lush dreamlike music, sitar-driven rock and playful vintage pop.', NULL),
    -- The Orange Peel Hour with Orange Peel | existing export description
    (1695358, 'wfmu', 'wfmu-the-orange-peel-hour-with-orange-peel', 'British-inspired 1960s music featuring sunshine pop, beat and psychedelia.', NULL),
    -- Music Only I Care About with Miss Mei | existing export description
    (1695359, 'wfmu', 'wfmu-music-only-i-care-about-with-miss-mei', 'An offbeat music archive of forgotten demos, private-press releases, outsider recordings and unusual discoveries.', NULL),
    -- This Is The Modern World with Trouble | existing export description
    (1695363, 'wfmu', 'wfmu-this-is-the-modern-world-with-trouble', 'An eclectic mix connecting jazz, French pop, soul and electronic sounds in an imaginative freeform style.', NULL),
    -- The Laughing Clock with DJ Peter | existing export description
    (1695364, 'wfmu', 'wfmu-the-laughing-clock-with-dj-peter', 'Jazz serves as the centre of a wide-ranging exploration of musical classics, obscure recordings and avant-garde sounds.', NULL),
    -- LIVE From Sheena\'s Jungle Room!! with Mr. Fab | existing export description
    (1695366, 'wfmu', 'wfmu-live-from-sheena-s-jungle-room-with-mr-fab', 'A theatrical retro nightclub atmosphere with rockabilly, lounge-style sounds and kitschy pop-culture references.', NULL),
    -- Krys O\'s Free-Form Roller Coaster | existing export description
    (1695368, 'wfmu', 'wfmu-krys-o-s-free-form-roller-coaster', 'A wide-open freeform selection spanning experimental musique concrète, easy listening and other contrasting styles.', NULL),
    -- Kick Out The Jams with Joey D | https://www.wfmu.org/playlists/shows/171624
    (1695371, 'wfmu', 'wfmu-kick-out-the-jams-with-joey-d', 'An energetic rock-oriented show inspired by the rebellious sounds and attitude of rock and roll.', NULL),
    -- Dark Night of the Soul with Julie | existing export description
    (1695374, 'wfmu', 'wfmu-dark-night-of-the-soul-with-julie', 'A moody mix from five decades of darker music, including goth, shoegaze, synthpop, psychedelia and darkwave, with occasional 1970s pop.', NULL),
    -- Sunrise Lamentations with Jeremiah | existing export description
    (1695381, 'wfmu', 'wfmu-sunrise-lamentations-with-jeremiah', 'A dawn-themed freeform mix of ambient textures, pop, dance music and playful electronic sounds.', NULL),
    -- Irene Trudel | existing export description
    (1695382, 'wfmu', 'wfmu-irene-trudel', 'A relaxing music programme featuring string-driven sounds and occasional live performances.', NULL),
    -- Hasta Mañana Monsieur! with Roy Santiago | existing export description
    (1695385, 'wfmu', 'wfmu-hasta-manana-monsieur-with-roy-santiago', 'Funky vintage bargain-bin records, Latin classics and exotic sounds chosen for a relaxed, seasonal atmosphere.', NULL),
    -- Hard Stuff with Frank in Queens | existing export description
    (1695386, 'wfmu', 'wfmu-hard-stuff-with-frank-in-queens', 'Guitar-driven late-1960s garage and early hard rock, with fuzz, heavy riffs and occasional newer selections.', NULL),
    -- Hooligan with Terre the DJ | existing export description
    (1695388, 'wfmu', 'wfmu-hooligan-with-terre-the-dj', 'A raw, energetic selection of glam, proto-punk, hard rock, pre-metal and Oi!-related music.', NULL),
    -- The Greatest Adventure with Greg from ZONE 5 | https://www.wfmu.org/playlists/shows/171419
    (1695391, 'wfmu', 'wfmu-the-greatest-adventure-with-greg-from-zone-5', 'An eclectic mix incorporating indie music, old international film songs and unusual soundtrack recordings, with playful vintage media references.', NULL),
    -- Garbage Time with Cornelius Warwick | https://www.wfmu.org/archiveplayer/?archive=298668&show=171345
    (1695392, 'wfmu', 'wfmu-garbage-time-with-cornelius-warwick', 'An eclectic music mix ranging from soul and country to experimental instrumentals, electronic music and synth-pop.', NULL),
    -- Global Grease with Kim Sorise | existing export description
    (1695393, 'wfmu', 'wfmu-global-grease-with-kim-sorise', 'An all-vinyl exploration of global grooves, jazz, soul, innovative beats and unexpected musical discoveries.', NULL),
    -- The Fantastic World of Kitten Sparkles with Kitten Sparkles AKA Don Bolles | existing export description
    (1695395, 'wfmu', 'wfmu-the-fantastic-world-of-kitten-sparkles-with-kitten-sparkles-aka-don-bolles', 'A surreal audio collage mixing glam and bubblegum, children''s records, ambient textures, sound oddities and occasional guests.', NULL),
    -- Strength Through Failure with Fabio | existing export description
    (1695397, 'wfmu', 'wfmu-strength-through-failure-with-fabio', 'An experimental freeform journey across noise, avant-garde music, jazz, psychedelia, krautrock, electronic music and rock.', NULL),
    -- The Funhouse with Harry Parmenter | existing export description
    (1695398, 'wfmu', 'wfmu-the-funhouse-with-harry-parmenter', 'An unpredictable rock music hour spotlighting unfamiliar recordings, with occasional musical history, commentary and anecdotes.', NULL),
    -- Five Miles To Midnight with The Knave | existing export description
    (1695400, 'wfmu', 'wfmu-five-miles-to-midnight-with-the-knave', 'A genre-hopping international mix with psychedelic rock, funk, disco, indie, jazz, blues, world music and a spotlight on Australia and New Zealand, sometimes with guests.', NULL),
    -- Friendly Persuasion with Otis Fodder | https://wfmu.org/playlists/shows/104717
    (1695401, 'wfmu', 'wfmu-friendly-persuasion-with-otis-fodder', 'A genre-shifting blend of sound oddities, vintage novelty recordings, soundtrack music and unusual discoveries.', NULL),
    -- Freaking Out with Kendraplex | existing export description
    (1695402, 'wfmu', 'wfmu-freaking-out-with-kendraplex', 'An experimental radio show where noise, drone and unusual recorded sounds mingle with calls, voicemail, spoken segments and playful audio effects.', NULL),
    -- Flot\'s Spot with Fatherflot | https://www.wfmu.org/archiveplayer/?archive=298861&show=171323
    (1695403, 'wfmu', 'wfmu-flot-s-spot-with-fatherflot', 'A pirate-radio-style music show featuring garage rock, punk and alternative music with irreverent humour.', NULL),
    -- Radio Futura with Pedro Futura | existing export description
    (1695404, 'wfmu', 'wfmu-radio-futura-with-pedro-futura', 'A broad exploration of Latin music across different countries, languages and cultural traditions, challenging narrow definitions of the genre.', NULL),
    -- Explorers Room with Flash Strap | https://freeform.wfmu.org/playlists/shows/171691
    (1695405, 'wfmu', 'wfmu-explorers-room-with-flash-strap', 'A transportive selection of global jazz, experimental recordings, international psychedelia and progressive music, crossing cultural and historical boundaries.', NULL),
    -- Transmissions from Echo Beach with Derek Westerholm and DJ Babs | existing export description
    (1695407, 'wfmu', 'wfmu-transmissions-from-echo-beach-with-derek-westerholm-and-dj-babs', 'An energetic freeform show ranging through motorik rhythms, disco, experimental electronics, punk and library music, with banter and occasional interviews.', NULL),
    -- destination: OUT with Jeff Golick | existing export description
    (1695410, 'wfmu', 'wfmu-destination-out-with-jeff-golick', 'Adventurous jazz, including exploratory recordings from the Destination: Out archive.', NULL),
    -- Diane\'s Kamikaze Fun Machine | https://www.wfmu.org/archiveplayer/?archive=299056&show=171649
    (1695412, 'wfmu', 'wfmu-diane-s-kamikaze-fun-machine', 'A loud and uncompromising selection of punk, metal, hardcore and noise, with spirited DJ commentary.', NULL),
    -- Discotech Underground with Kip Brown | existing export description
    (1695413, 'wfmu', 'wfmu-discotech-underground-with-kip-brown', 'A two-part vintage underground music show, starting with the driving sounds of a 1960s dance club before settling into trippy, psychedelic freeform selections.', NULL),
    -- PlayTime with Dylan | existing export description
    (1695415, 'wfmu', 'wfmu-playtime-with-dylan', 'A dreamy mix of progressive rock, psychedelic folk, film music, ambient recordings and lullabies.', NULL),
    -- Clowntronics with ATF | https://db.wfmu.org/playlists/shows/171566
    (1695422, 'wfmu', 'wfmu-clowntronics-with-atf', 'A tactile, late-night freeform mix of experimental recordings, electronic sounds and unusual pop, ranging from abrasive to soft and atmospheric.', NULL),
    -- Everybody\'s Songs with Cricket | existing export description
    (1695423, 'wfmu', 'wfmu-everybody-s-songs-with-cricket', 'A folk music programme celebrating collectively inherited songs shared across communities and generations.', NULL),
    -- Strong Style Chris Crash | existing export description
    (1695424, 'wfmu', 'wfmu-strong-style-chris-crash', 'An enthusiastic punk rock show mixing danceable pogo rhythms, wild rockers and emotional sing-along anthems.', NULL),
    -- Cat Bomb! Radio with Maggie Hertz! | existing export description
    (1695425, 'wfmu', 'wfmu-cat-bomb-radio-with-maggie-hertz', 'A playful pirate-radio-style sound collage featuring found cassette tapes, forgotten radio serials, French Canadian comedy and shortwave-radio textures.', NULL),
    -- Cheek In Tongues with Barno | https://wfmu.org/archiveplayer/?archive=298987&show=171599
    (1695427, 'wfmu', 'wfmu-cheek-in-tongues-with-barno', 'A music-and-humour programme with playful themed sets, including unexpected variations on familiar songs.', NULL),
    -- Marty McSorley | https://www.wfmu.org/playlists/BY
    (1695429, 'wfmu', 'wfmu-marty-mcsorley', 'A freeform mix of rock and other records, with occasional themed sets and on-air listener dedications.', NULL),
    -- Put The Needle On The Record with Billy Jam | existing export description
    (1695431, 'wfmu', 'wfmu-put-the-needle-on-the-record-with-billy-jam', 'A freeform music programme centred on hip-hop and rap but open to other genres.', NULL),
    -- The Bonsulator with DJ Bonce | https://wfmu.org/archiveplayer/?archive=299048&show=171542
    (1695434, 'wfmu', 'wfmu-the-bonsulator-with-dj-bonce', 'A genre-defying exploration spanning electronic and international music, experimental sounds, pop and novelty recordings.', NULL),
    -- Burbujas with Speedo Gonzo-Less | existing export description
    (1695435, 'wfmu', 'wfmu-burbujas-with-speedo-gonzo-less', 'An adventurous record-digging programme uncovering mostly hard-to-identify musical treasures from Mexico City''s flea markets and beyond.', NULL),
    -- Bucci | https://www.wfmu.org/playlists/shows/171625
    (1695436, 'wfmu', 'wfmu-bucci', 'An offbeat music and audio show featuring quirky thematic selections and unconventional sound adventures.', NULL),
    -- Acid Jazz Hands with Bronwyn Bishop | existing export description
    (1695437, 'wfmu', 'wfmu-acid-jazz-hands-with-bronwyn-bishop', 'Musical theatre songs beyond the usual favourites, including obscure musicals, intriguing flops, new work by emerging artists and occasional familiar hits.', NULL),
    -- Anima Mundi with Chinn | existing export description
    (1695438, 'wfmu', 'wfmu-anima-mundi-with-chinn', 'An otherworldly freeform mix of New Age, contemporary classical, avant-pop, Western sounds, experimental noise and musical curiosities.', NULL),
    -- What\'s Happening?!?! with Matt Clarke and Mike Sin | https://www.wfmu.org/playlists/shows/66452
    (1695439, 'wfmu', 'wfmu-what-s-happening-with-matt-clarke-and-mike-sin', 'A rock-and-soul music show evoking the vintage Sunset Strip and offshore radio era.', NULL),
    -- Atlantic Tunnel with Ed | existing export description
    (1695442, 'wfmu', 'wfmu-atlantic-tunnel-with-ed', 'A handpicked mod-flavoured pop selection exploring overlooked classics and newer records from the UK and beyond.', NULL),
    -- The Arbitrarium with Arb | https://wfmu.org/playlists/A2
    (1695444, 'wfmu', 'wfmu-the-arbitrarium-with-arb', 'An eccentric themed audio programme with a countercultural sensibility, mixing music and playful conceptual selections.', NULL),
    -- Crayons to Perfume with Glynis GirlGroupGirl | existing export description
    (1695446, 'wfmu', 'wfmu-crayons-to-perfume-with-glynis-girlgroupgirl', 'A groovy selection of girl-group recordings and themed explorations of pop from female vocal ensembles.', NULL),
    -- Drop-In | existing export description
    (1695447, 'wfmu', 'wfmu-drop-in', 'A rotating listener-hosted hour on the rock and soul stream, with each guest bringing a different musical selection.', NULL),
    -- Fringe Factory with DJ Vikki V | https://www.mixcloud.com/TheFringeFactory/
    (1695448, 'wfmu', 'wfmu-fringe-factory-with-dj-vikki-v', 'A fuzzy and energetic exploration of underground garage, psychedelia, freakbeat, soul and hard rock from the mid-1960s onward, with occasional interviews.', 'https://www.mixcloud.com/TheFringeFactory/'),
    -- 45minutes | https://45minutesblog.com/
    (1696321, 'blau', 'blau-45minutes', 'Indie pop from across the decades, rooted in the European and American scenes of the 1990s. Twee pop, folk, soul, Afrobeat, jazz, country and ambient sit alongside artist interviews, studio performances and concert reports.', 'https://45minutesblog.com/'),
    -- Mützes Plattenschrank | https://www.radioblau.de/en/sendung/?blau_start=2023-01-20
    (1696330, 'blau', 'blau-mutzes-plattenschrank', 'DJ Mütze plays favourite records from his personal collection, with occasional studio guests.', NULL),
    -- Zonic Radio Show | existing export description
    (1696349, 'blau', 'blau-zonic-radio-show', 'An adventurous exploration of music, literature and art, extending the Zonic cultural publication into radio through pop-culture features, experimental sound pieces, poetry and eclectic musical discoveries.', NULL),
    -- Allmähliche Zerkrümelung | https://www.radioblau.de/stream/?blau_broadcast=108883
    (1696353, 'blau', 'blau-allmahliche-zerkrumelung', 'A quirky cultural mix of books, comics, underground punk and cassette culture, with conversations about experimental music and independent releases.', 'https://blaubuch.wordpress.com/'),
    -- Gaffa | existing export description
    (1696366, 'radioz', 'radioz-gaffa', 'A cross-genre arts and music discussion exploring how people experience art, why they choose particular works and what those works mean to them.', NULL),
    -- Prends Moi La Tête | existing export description
    (1696533, 'lyl', 'lyl-prends-moi-la-tete', 'An introspective music and sound programme using artists'' work to express emotions, explore relationships and reflect on the people who shape us.', NULL),
    -- Brut:al Hour | existing export description
    (1696534, 'lyl', 'lyl-brut-al-hour', 'Dark, scattered atmospheres and forceful rhythms with an abrasive, moody sensibility.', NULL),
    -- Deena Abdelwahed | https://www.mixcloud.com/lylradio/r%C3%A9colte-de-deena-ad-deena-abdelwahed-10122026/
    (1696535, 'lyl', 'lyl-deena-abdelwahed', 'An exploratory selection of Arabic-influenced sounds, bass music, leftfield and experimental electronics, and contemporary club music.', NULL),
    -- Cool Side of the Pillow | existing export description
    (1696536, 'lyl', 'lyl-cool-side-of-the-pillow', 'A gentle late-night or early-morning blend of deep music, dub and tender sound textures.', NULL),
    -- Flur Discos | existing export description
    (1696537, 'lyl', 'lyl-flur-discos', 'A showcase of Portuguese music selected by Lisbon''s Flur Discos record shop.', NULL),
    -- O Munn | existing export description
    (1696538, 'lyl', 'lyl-o-munn', 'A guest-driven musical showcase inviting DJs, selectors and labels to share favourites, with occasional themed broadcasts.', NULL),
    -- Basta Now | existing export description
    (1696539, 'lyl', 'lyl-basta-now', 'Experimental music by women, trans and non-binary artists, spanning drones, field recordings, improvisation, noise, soundscapes and adventurous composition.', NULL),
    -- Mani | existing export description
    (1696541, 'lyl', 'lyl-mani', 'An adventurous mix of musical discoveries curated by Swedish producer and label founder Prins Emanuel.', NULL),
    -- Capharnaüm | existing export description
    (1696542, 'lyl', 'lyl-capharnaum', 'A wide-ranging record collection journey unearthing neglected gems, unusual artists and unexpected musical achievements.', NULL),
    -- Foraging | existing export description
    (1696543, 'lyl', 'lyl-foraging', 'An exploratory mix of electronic music, sound art and contemporary composition, drawing on the curator''s background in experimental performance.', NULL),
    -- Musica Per Sognare | existing export description
    (1696544, 'lyl', 'lyl-musica-per-sognare', 'A calming, eclectic selection of Balearic, ambient, organic, chill-out and dance music, pairing obscure records with contemporary discoveries.', NULL),
    -- tender alchemy | https://wmbr.mit.edu/cgi-bin/show?id=9542
    (1697569, 'wmbr', 'wmbr-tender-alchemy', 'A deep-listening blend of ambient, experimental, bass, dub and jazz, highlighting queer and QTBIPOC underground and DIY artists.', NULL),
    -- Machtdose | https://www.radiox.de/sendungen/machtdose
    (1698058, 'radiox', 'radiox-machtdose', 'A rotating exploration of contemporary independent music, sounds from global cities and freely licensed netlabel releases, with occasional interviews and a taste for the unusual.', 'https://www.machtdose.de'),
    -- Xinemascope | https://www.radiox.de/sendungen/xinemascope
    (1698059, 'radiox', 'radiox-xinemascope', 'A Frankfurt cinema magazine with reviews of new independent films and blockbusters, film classics, festival reports, interviews and news from the local cinema scene.', 'https://www.xinemascope.de'),
    -- FanOmania | https://www.radiox.de/sendungen/fanomania
    (1698064, 'radiox', 'radiox-fanomania', 'A fan-led programme devoted to Eintracht Frankfurt football, featuring club news, interviews with players and supporters, and independent, spirited criticism.', 'https://www.radiofanomania.de'),
    -- Orsinos Lied | https://www.querfunk.de/sendungen/orsinos-lied
    (1698075, 'bermudafunk', 'bermudafunk-orsinos-lied', 'A global music exploration ranging from cumbia-punk and Anatolian psychedelia to South African jazz, with background information about the recordings.', 'https://www.querfunk.de/sendungen/orsinos-lied'),
    -- Gelegentlich | existing export description
    (1698122, 'bermudafunk', 'bermudafunk-gelegentlich', 'A varied magazine of cultural and leisure discoveries, from theater and circus to concerts and sports.', NULL),
    -- Time Out with PJ | https://wfmu.org/archiveplayer/?archive=299110&show=171634
    (1698138, 'wfmu', 'wfmu-time-out-with-pj', 'An eclectic DIY freeform music mix spanning rock, bluegrass, soul, jazz and international records.', NULL),
    -- Yes, We Have No Mountains with Jan Turkenburg | existing export description
    (1698141, 'wfmu', 'wfmu-yes-we-have-no-mountains-with-jan-turkenburg', 'A survey of Dutch pop music history broadcast from Zwolle in the Netherlands.', NULL),
    -- Guelph Municipal Election candidates debate | existing export description
    (1699217, 'cfru', 'cfru-guelph-municipal-election-candidates-debate', 'Recorded or live debates between candidates for Guelph City Council, organized by ward.', NULL),
    -- IYRE | https://www.rinse.fm/episodes/iyre-07-12-2026-2300
    (1699350, 'kool', 'kool-iyre', 'Liquid and rolling drum and bass with an emphasis on highlighting artists from the Global South.', NULL),
    -- Still becoming with Doreen | existing export description
    (1699910, 'blau', 'blau-still-becoming-with-doreen', 'Personal conversations about identity, growth, mental health, culture and relationships. Doreen invites guests to reflect candidly on their experiences and the challenges of figuring out life.', NULL),
    -- Further in Fusion | existing export description
    (1699942, 'blau', 'blau-further-in-fusion', 'A genre-fluid music selection bringing together electronic sounds, jazz, funk, soul and indie, with an emphasis on musical crossover rather than rigid categories.', NULL),
    -- Anti-Music Club with Land Phil | existing export description
    (1700198, 'wfmu', 'wfmu-anti-music-club-with-land-phil', 'Extreme metal, grindcore, death metal, black metal and noise, with a high-intensity emphasis on blast beats.', NULL),
    -- Imer6ia | https://www.rinse.fm/shows/imer6ia
    (1701055, 'rinse-france', 'rinse-france-imer6ia', 'Immersive, exploratory electronic music ranging from bass and trap to techno, ambient and experimental sounds.', NULL),
    -- The Cave | existing export description
    (1701860, 'radioz', 'radioz-the-cave', 'A gentle, meditative music programme designed for relaxation, reflection and immersion in soft soundscapes.', NULL),
    -- Pizza Istanbul | existing export description
    (1701863, 'radioz', 'radioz-pizza-istanbul', 'Contemporary music from Italy and Turkey, mixed with humorous observations and conversations about culture, politics and life between countries.', NULL),
    -- Therese | https://wfmu.org/playlists/shows/37387
    (1701956, 'wfmu', 'wfmu-therese', 'A freeform programme that takes a digressive, spontaneous approach to its selections.', NULL),
    -- Blues Home | existing export description
    (1703785, 'radioz', 'radioz-blues-home', 'Blues across eras and regions, from early American recordings to contemporary European and African artists, with historical background and concert recommendations.', NULL),
    -- The Flange & Frigate with DJ GeorgyGirl | existing export description
    (1703966, 'wfmu', 'wfmu-the-flange-frigate-with-dj-georgygirl', 'A British-inspired selection of psychedelic music, delicate pop, mod sounds and lounge music with a retro pub atmosphere.', NULL),
    -- Wie schnell ist es jetzt | existing export description
    (1705755, 'bermudafunk', 'bermudafunk-wie-schnell-ist-es-jetzt', 'An evolving playlist drawn exclusively from the hosts'' records, spanning 1990s hardcore and punk, indie, metal, electronic music and techno, with personal commentary.', NULL),
    -- Wenn aus Erfahrung Wissen wird | existing export description
    (1707456, 'blau', 'blau-wenn-aus-erfahrung-wissen-wird', 'Conversations exploring lived experience as a source of knowledge, connecting guests'' personal stories with social power structures, scientific perspectives and uncertainty.', NULL),
    -- Take 42 | existing export description
    (1707575, 'bermudafunk', 'bermudafunk-take-42', 'Friendly and informative conversations about film scores, composers and soundtrack themes, accompanied by related music.', NULL),
    -- Gemeinsam für Demokratie | existing export description
    (1707577, 'bermudafunk', 'bermudafunk-gemeinsam-fur-demokratie', 'A community initiative''s program about democratic participation, political education, diversity and local civic engagement in Schriesheim.', NULL),
    -- Transgenderradio | https://radiocorax.de/transgenderradio/
    (1709363, 'blau', 'blau-transgenderradio', 'Queer-feminist community radio from Berlin examining gender identity and transgender and intersex experiences through discussion, interviews, cultural coverage and community news.', NULL),
    -- Geschichte der kommenden Welten | existing export description
    (1709394, 'blau', 'blau-geschichte-der-kommenden-welten', 'An exploration of left-wing and emancipatory history. Two hosts take turns recounting historical events, biographies and movements, focusing on struggles for a different and more equitable future.', NULL),
    -- Tiefton | existing export description
    (1709410, 'radioz', 'radioz-tiefton', 'An electronic music magazine favouring minimalist clicks and cuts and unconventional lounge sounds, with occasional more danceable turns.', NULL),
    -- Radio Soultrain | existing export description
    (1709420, 'radiox', 'radiox-radio-soultrain', 'Hip-hop, soul, funk and related groove-driven music, providing a platform for musicians in Frankfurt and the surrounding area.', NULL),
    -- Ping Pong mit dem Bolzers Mag | https://www.radiox.de/sendungen/ping-pong-mit-dem-bolzers-mag
    (1709421, 'radiox', 'radiox-ping-pong-mit-dem-bolzers-mag', 'A humorous musical duel between presenters, ranging from blues and rock ''n'' roll to metal, Eurodance and indie, with themed selections and banter about musical taste.', 'https://www.bolzers.com'),
    -- Distinct Vibes | existing export description
    (1709478, 'bermudafunk', 'bermudafunk-distinct-vibes', 'Deep, atmospheric, bass-oriented electronic and organic music, moving from featured new releases and artist selections to guest DJ mixes, breakbeats and dancefloor sounds.', NULL),
    -- The Crescent City Connection with Jason Isaac | existing export description
    (1709552, 'wfmu', 'wfmu-the-crescent-city-connection-with-jason-isaac', 'New Orleans and Louisiana music from the classic R&B era to the present, including funk, soul, blues and rock.', NULL),
    -- DISCOKRACH mit Hirsch | existing export description
    (1711324, 'radiox', 'radiox-discokrach-mit-hirsch', 'A dance-floor-oriented exploration of contemporary club music and disco''s legacy, moving through house, techno, electro and drum and bass, mixing established and emerging sounds.', NULL),
    -- frei² | existing export description
    (1711391, 'bermudafunk', 'bermudafunk-frei2', 'Openly licensed music across genres, including mixes, with commentary and related artist or label information.', NULL),
    -- Dr. Pongs Praxis für angewandten Spieltrieb | https://www.radiox.de/sendungen/dr-pongs-praxis
    (1715132, 'radiox', 'radiox-dr-pongs-praxis-fur-angewandten-spieltrieb', 'A video game culture magazine focused on noteworthy new games, occasional hardware developments and important classics from gaming history.', 'https://www.drpong.de'),
    -- united.kids | existing export description
    (1715198, 'bermudafunk', 'bermudafunk-united-kids', 'Punk and hardcore music with forgotten gems, obscure new releases and knowledgeable commentary.', NULL),
    -- TSIN-AT | existing export description
    (1715199, 'bermudafunk', 'bermudafunk-tsin-at', 'Social and cultural news for Mannheim''s Eritrean community, along with news from Eritrea, music and interviews with experts.', NULL),
    -- Zoe B, the source unlimited | existing export description
    (1715222, 'wfmu', 'wfmu-zoe-b-the-source-unlimited', 'An unpredictable sonic collage spanning cosmic synth music, heavy psychedelia, international pop and new experimental bedroom recordings.', NULL),
    -- Vaya Radio Show | existing export description
    (1716985, 'blau', 'blau-vaya-radio-show', 'An irreverent Leipzig radio show mixing wide-ranging discussions, guests and unexpected musical selections, with little regard for genre boundaries.', NULL),
    -- NaturparkReporter:innen | existing export description
    (1717015, 'blau', 'blau-naturparkreporter-innen', 'Audio reports made with schoolchildren from Saxony''s nature parks, connecting regional experiences and local environments with broader educational themes.', NULL),
    -- PAST/PHORWARD | existing export description
    (1717031, 'radioz', 'radioz-past-phorward', 'A deep dive into underground rock and other musical obscurities from the past five decades, exploring local scenes, forgotten styles and connections to contemporary bands.', NULL),
    -- Tommy and Brit | existing export description
    (1717039, 'radioz', 'radioz-tommy-and-brit', 'Britpop and alternative pop beyond the mainstream, with music history, interviews, reviews and discoveries of lesser-known artists.', NULL),
    -- Thema Mensch | existing export description
    (1717102, 'bermudafunk', 'bermudafunk-thema-mensch', 'Personal conversations with artists, entrepreneurs, community members and other guests about their projects, achievements and life experiences.', NULL),
    -- fastandquiet | existing export description
    (1717105, 'bermudafunk', 'bermudafunk-fastandquiet', 'Independent, electronic and singer-songwriter music discoveries, emphasizing new albums beyond mainstream singles, with concert news and reports.', NULL),
    -- Primal Ice Cream with Solo Mon | https://www.wfmu.org/playlists/shows/169679
    (1717164, 'wfmu', 'wfmu-primal-ice-cream-with-solo-mon', 'A playful sound-adventure programme that explores electronic music and unusual global records through an alternative-healing theme.', NULL),
    -- Essen Trinken Männer und Frauen | existing export description
    (1718919, 'blau', 'blau-essen-trinken-manner-und-frauen', 'A bilingual German and Chinese programme combining everyday stories, food, health, cultural traditions and personal conversations with music and occasional social and political discussion.', NULL),
    -- TRAP Radio | https://www.radiox.de/sendungen/trap-radio
    (1718949, 'radiox', 'radiox-trap-radio', 'A German-Turkish bilingual hip-hop programme focused on Turkish rap, featuring new tracks, classics, exclusives and interviews with emerging and established artists.', 'https://www.facebook.com/trapradioffm'),
    -- International Day of Persons with Disabilities | existing export description
    (1719510, 'cfru', 'cfru-international-day-of-persons-with-disabilities', 'Special interviews exploring disability, accessibility, advocacy, community supports and personal experiences of disability, including sports and community radio.', NULL),
    -- Lasershow | existing export description
    (1722757, 'radiox', 'radiox-lasershow', 'A home cinema magazine reviewing films on physical media, from action to experimental cinema, including obscure releases, bonus features and related books, music and photography.', NULL),
    -- südnordfunk | existing export description
    (1722825, 'bermudafunk', 'bermudafunk-sudnordfunk', 'Reports and interviews on global North-South inequality, including colonialism, trade, migration, social movements, racism, women''s rights and ecology.', NULL),
    -- DVDE | https://www.rinse.fm/shows/dvde
    (1723836, 'rinse-france', 'rinse-france-dvde', 'Detailed dancefloor selections spanning disco, funk, Chicago and Detroit house, acid house and electro.', NULL),
    -- Extrablau | existing export description
    (1724607, 'blau', 'blau-extrablau', 'A music magazine featuring new releases, artist interviews, special features and concert recommendations, spanning emerging local talent and established international performers.', NULL),
    -- Stimme erfahren | existing export description
    (1724635, 'blau', 'blau-stimme-erfahren', 'A community radio project showcasing women, trans, intersex, agender and non-binary participants, particularly people aged 55 and over.', NULL),
    -- Wendefokus | existing export description
    (1724636, 'blau', 'blau-wendefokus', 'Oral histories of the fall of the Berlin Wall and German reunification, examining personal experiences of political change, newly opened possibilities and the gap between individual and collective memory.', NULL),
    -- Grünfunk | existing export description
    (1724646, 'radioz', 'radioz-grunfunk', 'A locally focused environmental magazine for Nuremberg, exploring sustainability, urban nature, mobility, food, resources and community-led ecological initiatives.', NULL),
    -- Kopf im Ohr | existing export description
    (1724729, 'bermudafunk', 'bermudafunk-kopf-im-ohr', 'Literary readings, book reviews, author features and cultural commentary by writers in the Rhine-Neckar area, with music ranging from classical to pop.', NULL),
    -- Dave Emory | https://www.wfmu.org/playlists/DX
    (1724854, 'wfmu', 'wfmu-dave-emory', 'Political and historical commentary from an anti-fascist perspective, focusing on fascism and the host''s interpretations of concealed power networks.', NULL),
    -- bermudafunk.um | existing export description
    (1728543, 'bermudafunk', 'bermudafunk-bermudafunk-um', 'A humorous and informative magazine combining politics, culture, history, unusual stories, event tips and carefully chosen music.', NULL),
    -- Talking Head | existing export description
    (1728545, 'bermudafunk', 'bermudafunk-talking-head', 'Eclectic musical selections with relaxed, anecdotal commentary on songs and artists, sometimes joined by a guest who introduces a theme and music.', NULL),
    -- Lieder und Worte | existing export description
    (1730447, 'bermudafunk', 'bermudafunk-lieder-und-worte', 'German-language songwriting and lyrics across eras, including singer-songwriter traditions, rap, pop and politically engaged music, with reflective commentary.', NULL),
    -- The Modern World | existing export description
    (1730726, 'kzsu', 'kzsu-the-modern-world', 'An energetic mix of mod, ska, punk, power pop, Northern soul, Britpop, reggae and dub from around the world.', NULL),
    -- Female Energy Flow | existing export description
    (1732843, 'radioz', 'radioz-female-energy-flow', 'Interview-led profiles of women and queer people working across the music industry, exploring creative careers and gender in fields from production to journalism, with music across many genres.', NULL),
    -- Frames | existing export description
    (1732844, 'radioz', 'radioz-frames', 'A cinema magazine with film reviews, interviews, festival coverage and recommendations, mainly devoted to independent and alternative films and accompanied by soundtracks.', NULL),
    -- DoppelPass on Air | existing export description
    (1732923, 'bermudafunk', 'bermudafunk-doppelpass-on-air', 'A football program by and for SV Waldhof fans, featuring interviews with players and club officials and questions from supporters.', NULL),
    -- PRESSING | existing export description
    (1732925, 'bermudafunk', 'bermudafunk-pressing', 'A critical look at sport as a reflection of society, addressing racism, antisemitism, xenophobia, homophobia and related issues rather than scores or standings.', NULL),
    -- Live from Studio 3 | existing export description
    (1733146, 'threed', 'threed-live-from-studio-3', 'Live studio performances by visiting bands and musicians, bringing the energy of local live music directly to the radio.', NULL),
    -- Jazz Classics | existing export description
    (1733209, 'kzsu', 'kzsu-jazz-classics', 'Classic jazz from the 1950s and 1960s, focusing each episode on one major artist''s life and recordings.', NULL),
    -- VINTAGE WINE | existing export description
    (1733210, 'kzsu', 'kzsu-vintage-wine', 'An exploration of recordings from the 1940s through the 1970s, including urban blues, jazz, R&B, country and rock, with live concert material.', NULL),
    -- Meta Space | https://radio-okj.de/sender/sendungen/metaspace/; https://www.radioblau.de/redaktion/meta-space/
    (1734703, 'blau', 'blau-meta-space', 'Queer-feminist conversations, studio guests and on-location reporting from Weimar''s Metaware network, alongside pop and indie selections and features highlighting women and gender-diverse musicians.', 'https://radio-okj.de/sender/sendungen/metaspace/'),
    -- Frau Korn | existing export description
    (1734752, 'radioz', 'radioz-frau-korn', 'A participatory conversation show that brings contrasting perspectives on everyday topics together, presented with a mischievous Franconian sense of humour.', NULL),
    -- FKT | existing export description
    (1734821, 'bermudafunk', 'bermudafunk-fkt', 'Experimental, deconstructed, minimal, electronic, punk, synth and wave music presented with detailed commentary, eccentric facts and playful, unpredictable themes.', NULL),
    -- Pride Time | existing export description
    (1735229, 'rdl', 'rdl-pride-time', 'An LGBTQIA+ youth programme discussing queer films, television and books, as well as current issues and events relevant to the community.', NULL),
    -- Langsamfahrt | existing export description
    (1736641, 'blau', 'blau-langsamfahrt', 'A magazine programme devoted to railway topics.', NULL),
    -- Durchgeknallt | https://www.radio-z.net/redaktionen/durchgeknallt/
    (1736654, 'radioz', 'radioz-durchgeknallt', 'A mental health and psychiatry programme featuring people with lived experience, families and professionals discussing diagnoses, treatment and everyday life, interspersed with music.', 'https://www.facebook.com/@redaktiondurchgeknallt'),
    -- Mach mal langsam | existing export description
    (1736660, 'radioz', 'radioz-mach-mal-langsam', 'An experimental mix of music, sound and spoken texts, moving through hypnotic, challenging, polyrhythmic and futuristic sonic terrain.', NULL),
    -- Jazz 91.8 | https://www.radiox.de/sendungen/jazz-918
    (1736671, 'radiox', 'radiox-jazz-91-8', 'A jazz magazine covering local Frankfurt and international artists, new recordings, interviews, news and jazz history, including its connections to other musical styles.', 'https://www.facebook.com/jazzmadassradiopage'),
    -- Your Boy Black Helmet Radio with DJ Black Helmet | existing export description
    (1736761, 'wfmu', 'wfmu-your-boy-black-helmet-radio-with-dj-black-helmet', 'A groove-centred exploration of records from different genres, continents and eras, chosen for an uplifting, wave-riding listening experience.', NULL),
    -- We Love JA | existing export description
    (1737004, 'lyl', 'lyl-we-love-ja', 'Reggae and related Jamaican musical culture, with each episode exploring a different style, period or artist.', NULL),
    -- LA PISTE AU SOUPLEX | existing export description
    (1737005, 'lyl', 'lyl-la-piste-au-souplex', 'A dance music journey exploring acid culture and rave-associated rhythms.', NULL),
    -- Sentimentalism | existing export description
    (1737006, 'lyl', 'lyl-sentimentalism', 'An eclectic exploration of music at the intersection of guitars and electronic sounds.', NULL),
    -- gamut | existing export description
    (1737007, 'lyl', 'lyl-gamut', 'A genre-crossing musical selection tracing subtle connections between different sounds.', NULL),
    -- Seoul Maemi | existing export description
    (1737008, 'lyl', 'lyl-seoul-maemi', 'A relaxed selection of fourth-world sounds and leftfield ambient music curated by Seoul duo Salamanda.', NULL),
    -- Back To The World | https://lyl.live/schedule; https://b2w1.bandcamp.com/
    (1737009, 'lyl', 'lyl-back-to-the-world', 'A Melbourne cassette-label showcase featuring selections by the imprint''s artists and guests.', NULL),
    -- Love Penalty | existing export description
    (1737010, 'lyl', 'lyl-love-penalty', 'A soulful selection of soul, jazz and funk from Lyon DJ Waxist.', NULL),
    -- Nachtclub | existing export description
    (1738507, 'radioz', 'radioz-nachtclub', 'An overnight programme with rotating local DJs and changing musical approaches, including editions dedicated to extended tracks spanning rock, blues, country and metal.', NULL),
    -- Digital Sting Radio Hour | existing export description
    (1738847, 'lyl', 'lyl-digital-sting-radio-hour', 'A free-flowing vinyl exploration of dub and its wider musical connections across past, present and future sounds.', NULL);

START TRANSACTION;
UPDATE shows AS s
JOIN described_show_summaries AS r ON s.id = r.id AND s.source = r.source AND s.slug = r.slug
SET s.ai_desc = r.ai_desc
WHERE NULLIF(TRIM(s.`desc`), '') IS NOT NULL
  AND NULLIF(TRIM(s.ai_desc), '') IS NULL
  AND r.ai_desc IS NOT NULL;
SELECT ROW_COUNT() AS ai_descriptions_written;

UPDATE shows AS s
JOIN described_show_summaries AS r ON s.id = r.id AND s.source = r.source AND s.slug = r.slug
SET s.ext_link = r.ext_link
WHERE NULLIF(TRIM(s.`desc`), '') IS NOT NULL
  AND NULLIF(TRIM(s.ext_link), '') IS NULL
  AND r.ext_link IS NOT NULL;
SELECT ROW_COUNT() AS external_links_written;
COMMIT;
DROP TEMPORARY TABLE described_show_summaries;
