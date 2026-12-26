class_name Wx
## The words of the map and of the free-roam street, one column per language in the order of Tx.LANGS. Kept apart from text.gd so that this module can be built by itself.
const TABLE := {
	"map.title": ["澳門街場", "Courts of Macau"],
	"map.crowns": ["{0} 個皇冠", "{0} crown|{0} crowns"],
	"map.all": ["全圖", "Overview"],
	"map.near": ["近看", "Close up"],
	"map.back": ["返回", "Back"],
	"map.keys": ["方向鍵：走到下一站　Enter：選擇　M：全圖　Esc：返回", "Arrows: walk   Enter: choose   M: overview   Esc: back"],
	"map.pad": ["搖桿：走到下一站　A：選擇　Y：全圖　B：返回", "Stick: walk   A: choose   Y: overview   B: back"],
	"map.touch": ["輕觸球場，走過去", "Tap a court to walk there"],
	"map.new": ["新地點開放：{0}", "New place open: {0}"],
	"map.stop": ["去哪一站？", "Which stop?"],
	"map.stop_touch": ["輕觸一個站，再按搭巴士", "Tap a stop, then ride"],
	"map.stop_keys": ["方向鍵：選站　Enter：搭巴士　M：全圖　Esc：返回", "Arrows: choose   Enter: ride   M: overview   Esc: back"],
	"map.stop_pad": ["搖桿：選站　A：搭巴士　Y：全圖　B：返回", "Stick: choose   A: ride   Y: overview   B: back"],
	"card.ride": ["搭巴士", "Ride"],
	"card.ride_sub": ["下一站：{0}", "Next stop: {0}"],
	"card.here": ["你在這一站", "You are at this stop"],
	"card.nostop": ["這裏未有巴士站", "No stop here yet"],
	"sport.basketball": ["籃球", "Basketball"],
	"sport.football": ["足球", "Football"],
	"card.rep": ["名聲", "Reputation"],
	"card.play": ["開波：{0}", "Play {0}"],
	"card.next": ["下一隊：{0}　贏了名聲 +{1}", "Next team: {0}   Win: +{1} rep"],
	"card.next_full": ["下一隊：{0}", "Next team: {0}"],
	"card.next_king": ["下一個挑戰者：{0}　守住王座", "Next challenger: {0}   Defend your crown"],
	"card.next_king_rep": ["下一個挑戰者：{0}　守得住名聲 +{1}", "Next challenger: {0}   Win: +{1} rep"],
	"card.king": ["挑戰{1}場主 {0}", "{1} king: {0}"],
	"card.king_sub": ["程度：{0}　贏了得皇冠，名聲 +{1}", "Level: {0}   Win: the crown, +{1} rep"],
	"card.holder": ["場主：{0}", "King: {0}"],
	"card.you": ["你是場主", "You are the king"],
	"card.need_king": ["名聲到 {0}，場主就會應戰", "At {0} reputation the king accepts"],
	"card.soon": ["{0}：即將開放", "{0}: coming soon"],
	"card.walk": ["四處走走", "Walk around"],
	"card.walk_sub": ["在街上自由走動", "Explore the street"],
	"card.locked": ["未開放", "Not open yet"],
	"card.locked_d": ["先在{0}打出名氣（名聲 {1}）", "Earn a name at {0} first (rep. {1})"],
	"street.map": ["地圖", "Map"],
	"street.take": ["取球", "Get ball"],
	"street.put": ["放下球", "Put down"],
	"street.game": ["開賽", "Play"],
	"street.ask": ["我們三個人齊了，來一場？", "We are three. Want a game?"],
	"street.ask_f": ["波在這裏，籠是空的。三對三？", "Ball is here, the cage is free. Three on three?"],
	"street.call": ["這邊！來一場籃球？", "Over here! Basketball?"],
	"street.call_f": ["這邊！來一場足球？", "Over here! Football?"],
	"street.talk": ["聊天", "Talk"],
	"street.pet": ["摸貓", "Pet cat"],
	"street.look": ["看看", "Look"],
	"street.slide": ["上滑梯", "Slide"],
	"street.bus": ["搭巴士", "Take bus"],
	"street.down": ["落樓搭巴士", "Go down"],
	"street.king": ["場主", "The king"],
	"street.bye": ["好", "OK"],
	"street.yes": ["開賽", "Let's play"],
	"street.later": ["下次吧", "Later"],
	"street.hint_keys": ["WASD：走　Shift：跑　Q、E：看四周　M：地圖", "WASD: walk   Shift: run   Q, E: look around   M: map"],
	"street.hint_pad": ["左搖桿：走　RT：跑　右搖桿：看四周　B：地圖", "Left stick: walk   RT: run   Right stick: look   B: map"],
	"street.hint_touch": ["左邊推着走，推盡便跑；右邊拖動看四周", "Left thumb walks, push far to run; drag on the right to look"],
	"king.ask": ["你的名字傳到我這裏了。想要皇冠？", "I have heard your name. You want the crown?"],
	"king.go": ["挑戰場主", "Challenge the king"],
	"king.wait": ["這裏的場主是我。名聲到 {0} 再來找我，你現在有 {1}。", "I am the king here. Come back with {0} reputation. You have {1}."],
	"king.yours": ["皇冠是你的了，好好守住它。想練習，就找那邊三個人。", "The crown is yours now. Look after it. Those three over there are waiting for a game."],
	"by.king": ["場主 {0}", "{0}, the king"],
	"by.keeper": ["看場伯伯", "Court keeper"],
	"by.auntie": ["樓上阿姨", "Lady upstairs"],
	"by.uncle": ["下棋阿叔", "Chess uncle"],
	"by.kid": ["放學小孩", "Schoolkid"],
	"by.cat": ["籃板", "Backboard"],
	"by.look": ["你看到", "You see"],
	"by.kwong": ["報紙檔光伯", "Uncle Kwong, paper stand"],
	"by.long": ["朗仔", "Long"],
	"by.hoi": ["海叔", "Uncle Hoi"],
	"by.choi": ["彩姨", "Auntie Choi"],
	"by.mei": ["小美", "Mei"],
	"by.ching": ["畫畫的阿晴", "Ching, sketching"],
	"by.tak": ["德叔", "Uncle Tak"],
	"by.yung": ["容姨", "Auntie Yung"],
	"by.kit": ["跑步的阿傑", "Kit, runner"],
	"by.ming": ["明仔", "Ming"],
	"by.lam": ["圖書館林姨", "Auntie Lam, library"],
	"by.kin": ["看船的阿堅", "Kin, ship watcher"],
	"by.sum": ["阿心", "Sum"],
	"say.keeper.0": ["六點才亮燈。趁還有太陽，多射幾球。", "The lights come on at six. Shoot a few while there is still sun."],
	"say.keeper.1": ["籃板又跑出去了。我說那隻貓。見到牠，叫牠回來吃飯。", "Backboard ran off again. The cat, I mean. If you see him, dinner is ready."],
	"say.keeper.2": ["這個籃框我上過三次油，它比我還硬朗。", "I have painted that rim three times. It is in better shape than I am."],
	"say.auntie.0": ["我家窗口正對籃框，你們每一球我都看得見。", "My window faces the hoop. I see every single shot."],
	"say.auntie.1": ["打完記得喝水，不要坐在風口。", "Drink something after the game, and keep out of the draught."],
	"say.auntie.2": ["巷口那家涼茶，輸了去喝，特別苦。", "The herbal tea on the corner tastes extra bitter after a loss."],
	"say.uncle.0": ["下棋和打波一樣，看三步才動一步。", "Chess is like ball. Look three moves ahead, then make one."],
	"say.uncle.1": ["別擋着光，我就快將軍了。", "Mind the light, please. I am about to mate him."],
	"say.uncle.2": ["鐵籠那邊踢得真響，就是沒有人傳球。", "Plenty of noise from that cage. Nobody passes, though."],
	"say.kid.0": ["媽媽說天黑就要回家。現在算天黑嗎？", "Mum says home when it gets dark. Does this count as dark?"],
	"say.kid.1": ["你見過一隻橙色的貓嗎？牠從來不讓我抱。", "Have you seen an orange cat? He never lets me hold him."],
	"say.kid.2": ["我長大要射三分，然後去踢足球。同一日。", "When I grow up I will shoot threes, and then play football. On the same day."],
	"say.cat.0": ["喵。", "Meow."],
	"say.cat.1": ["（牠翻了個身，繼續睡。）", "(He rolls over and goes on sleeping.)"],
	"say.kwong.0": ["看報紙的人少了，問路的人多了。兩樣都是我的生意。", "Fewer people read papers, more people ask the way. I look after both."],
	"say.kwong.1": ["這個時候，太陽把廣場曬成橙色，黑白報紙也有了顏色。", "At this hour the sun turns the square orange. Even the black and white pages look coloured."],
	"say.kwong.2": ["人人都說我像塔石那個看場的。當然像，他是我哥哥。", "They all say I look like the court keeper at Tap Seac. I should. He is my brother."],
	"say.long.0": ["這個噴泉，我跑一圈要四十六步。明天要四十五步。", "Once round this fountain is forty-six steps. Tomorrow I want forty-five."],
	"say.long.1": ["鐵籠裏的哥哥說，等我再高一點就可以踢。", "The big ones in the cage say I can play when I am a bit taller."],
	"say.long.2": ["媽媽在樓上做飯。她一叫，全個廣場都聽到。", "Mum is cooking upstairs. When she calls, the whole square hears it."],
	"say.hoi.0": ["以前這裏看得見海。現在看得見別人的天台，也不錯。", "You could see the sea from here once. Now I see other people's roofs. Not bad either."],
	"say.hoi.1": ["球飛出天台，自己落八樓去拿。當練氣。", "If the ball goes over the edge, you fetch it. Eight floors. Good for your wind."],
	"say.hoi.2": ["天台的地不平，拍波要拍低一點。", "The roof is not quite flat. Keep your dribble low."],
	"say.choi.0": ["你們打波，我晾衣服，大家都要看風。", "You play, I do the washing. We both watch the wind."],
	"say.choi.1": ["球打中我的衣服，就要幫我再晾一次。", "If your ball hits my washing, you hang it up again."],
	"say.choi.2": ["八樓沒有電梯，上得來的都是真心想來的人。", "Eight floors and no lift. Whoever comes up here means it."],
	"say.mei.0": ["他們射籃，我幫他們數。最多一次連入九球。", "I count when they shoot. The most was nine in a row."],
	"say.mei.1": ["我家就在下面。你們拍波，我在床上也聽到。", "I live just below. When you dribble I hear it in bed."],
	"say.mei.2": ["上來天台要走很多級。我數到九十九就不數了。", "It is a lot of steps up to this roof. I stop counting at ninety-nine."],
	"say.ching.0": ["你射籃的樣子不錯。站定一秒，我就畫到了。", "Nice shooting form. Stand still for one second and I have it."],
	"say.ching.1": ["晚上只要三個顏色：藍、黃，和你們的球衣。", "At night I need three colours: blue, yellow, and your shirts."],
	"say.ching.2": ["不要看我的畫，未畫完。好吧，看一眼。", "Do not look at my drawing, it is not finished. All right, one look."],
	"say.tak.0": ["晚上的湖沒有聲音，只有你們的球在響。不要緊，我聽慣了。", "The lake makes no sound at night. Only your ball does. Never mind, I am used to it."],
	"say.tak.1": ["看見對岸那座塔亮燈，我就知道走了一半。", "When I see the lights of the tower over there, I know I am half way round."],
	"say.tak.2": ["枱抹好了。坐下來休息，不用客氣。", "The table is clean. Sit down and rest a little."],
	"say.yung.0": ["早上我們在這裏練功，之後就輪到你們。", "In the morning we do our exercises here. After that it is your turn."],
	"say.yung.1": ["海邊風大，打完波記得喝水。", "It is windy by the sea. Remember to drink after the game."],
	"say.yung.2": ["長椅是給人坐的，不是給籃球坐的。算了，放吧。", "Benches are for people, not for basketballs. Oh well, leave it there."],
	"say.kit.0": ["跑步最難的不是最後一圈，是出門。", "The hard part of running is not the last lap. It is getting out of the door."],
	"say.kit.1": ["你打波，我跑步，都是同一個海邊的人。", "You play ball, I run. We belong to the same waterfront."],
	"say.kit.2": ["由科學館跑過來，我要六分鐘。快的時候。", "From the Science Center to here I need six minutes. On a good day."],
	"say.ming.0": ["跌在草地上不痛。我跌過兩次。", "Falling on the grass does not hurt. I did it twice."],
	"say.ming.1": ["那邊水池會自己下雨，天上沒有雲也下！", "The pool over there makes its own rain, even without a cloud!"],
	"say.ming.2": ["我的波在家裏。媽媽說它也要休息。", "My ball is at home. Mum says it needs a rest too."],
	"say.lam.0": ["圖書館在地下，不熱。踢完波可以進來坐，手要先抹一抹。", "The library is under the ground and nice and cool. Come in after the game, but wipe your hands first."],
	"say.lam.1": ["入球可以大聲叫，書不會生氣，我也不會。", "Shout when you score. The books will not mind, and nor will I."],
	"say.lam.2": ["足球書一借出去就沒有人還。我當是好事。", "Nobody ever brings the football books back. I take it as a good sign."],
	"say.kin.0": ["白色那隻船每晚都準時，比我準時。", "That white ship is on time every night. Better than me."],
	"say.kin.1": ["坐在這裏，踢波聲在後面，水聲在前面，最好。", "Sitting here I have the game behind me and the water in front. Just right."],
	"say.kin.2": ["在橋上走，不知道橋有多長。坐在橋邊才知道。", "On the bridge you never notice how long it is. From down here you do."],
	"say.sum.0": ["這裏晚上來最好，橋上的燈全部亮着。", "Come here in the evening, when all the lamps on the bridge are lit."],
	"say.sum.1": ["跑步的走這邊，踢波的走那邊，淋水的走中間。", "Runners on this side, footballers on that side, and me in the middle with the water."],
	"say.sum.2": ["近水那張長椅最大風，也最好坐。", "The bench by the water gets the most wind. It is also the best one."],
	"story.hello": ["新面孔。球就在場中間，隨便拿。想比賽，問那三個。", "New face. The ball is on the court, help yourself. For a game, ask those three."],
	"story.first_win": ["我在樓上晾衣服，也聽到你入球。明天再來吧。", "I heard that basket from my laundry line. Come back tomorrow."],
	"story.first_loss": ["輸了又怎樣？有人記得你的樣子，已經贏了一半。", "So you lost. They remember your face now. That is half of it."],
	"story.both": ["籃球又行，足球又行，也留點機會給別人吧。", "Basketball and football too? Leave something for the rest of us."],
	"story.crown": ["你就是這裏的王？可以教我那一招嗎？", "You are the king here? Can you teach me that move?"],
	"story.bridge": ["過了大橋就是氹仔。那邊的人把我們當遊客。", "Over the bridge is Taipa. They think we are tourists over there."],
	"story.king": ["起初你問我球在哪裏。現在全城問我你在哪裏。", "You once asked me where the ball was. Now the whole city asks me where you are."],
	"story.cat": ["喵。（找到了，海報上那隻貓。牠讓你摸了兩下。）", "Meow. (Found him, the cat from the poster. You may stroke him twice.)"],
	"story.cat_home": ["你找到籃板了？牠自己會回來，每晚都是。多謝你。", "You found Backboard? He comes home by himself, every night. Thank you."],
	"story.rep": ["名聲 +{0}", "Reputation +{0}"],
	"story.paper_1": ["塔石看場那個是我哥哥，他每日要看體育版。你搭巴士去，幫我說一聲：我留了一份給他。", "The court keeper at Tap Seac is my brother, and he never misses the sports page. If you take the bus there, tell him I kept one for him."],
	"story.paper_2": ["我弟弟留了報紙給我？你跟他說，星期日我過去，兩個人一起飲茶。", "My brother kept me a paper? Tell him I will come over on Sunday, and we will have tea together."],
	"story.paper_3": ["星期日飲茶？好，我多放一張椅。多謝你走這一次。", "Tea on Sunday? Good, I will put out a second chair. Thank you for the trip."],
	"story.boat_1": ["我用報紙做了一隻船，放了在噴泉裏。你高，到那邊幫我看看，它還在不在？", "I made a boat out of newspaper and put it in the fountain. You are tall. Look from over there for me: is it still afloat?"],
	"story.boat_2": ["（水聲很大。水花後面，一隻小紙船在池邊慢慢走圈。）", "(The water is loud. Behind the spray a small paper boat goes slowly round along the edge.)"],
	"story.boat_3": ["還在走？光伯說體育版的紙做船最好，他說得對！", "Still going round? Uncle Kwong said the sports page makes the best boats. He was right!"],
	"story.lamp_1": ["我每日都上來看燈塔。今日太陽太大，我看不清。你到那邊幫我看看，燈亮了沒有？", "I come up every day to see the lighthouse. Today the sun is too strong for my eyes. Look from over there: is the lamp on yet?"],
	"story.lamp_2": ["（燈塔在山上，白得發亮。四面的樓高了，還是一眼就認得它。燈還未亮。）", "(The lighthouse shines white on its hill. The houses have grown, but you know it at once. The lamp is not on yet.)"],
	"story.lamp_3": ["未亮？那就是天還未黑，你們還可以多打一場。", "Not yet? Then it is not dark yet, and you have time for one more game."],
	"story.wash_1": ["對面那排衣服是我早上晾的。你走過時幫我看看，乾了沒有？", "I hung that line on the other side this morning. When you pass, have a look for me. Is it dry?"],
	"story.wash_2": ["（風把一件衣服吹到你面前。它乾了，後面那件還在滴水。）", "(The wind blows a shirt right in front of you. It is dry. The one behind it still drips.)"],
	"story.wash_3": ["還有一件滴水？那就再晾一場波的時間。你打完，我收。", "One still drips? Then it can hang for one more game. When you are done, I take it in."],
	"story.knows_1": ["海叔說，燈塔認得這裏每一個人。是真的嗎？你幫我問他，我不好意思。", "Uncle Hoi says the lighthouse knows everybody here. Is that true? Please ask him. I am too shy."],
	"story.knows_2": ["我是說，這裏每一個人都認得燈塔。她聽反了。不過她說的更好，不要改。", "I said everybody here knows the lighthouse. She heard it the wrong way round. But hers is better. Leave it."],
	"story.knows_3": ["即是真的！那我今晚跟它打個招呼。", "So it is true! Then tonight I will say hello to it."],
	"story.lake_1": ["我畫這座大橋畫了三晚，總是不像。你去欄杆那邊看看，水裏面的大橋是怎樣的？", "Three nights I have drawn this bridge, and it never looks right. Go to the rail and look. What is the bridge like in the water?"],
	"story.lake_2": ["（水裏的大橋是金色的，一條一條，風一吹就慢慢分開。）", "(In the water the bridge is gold, in long strips that slowly come apart when the wind blows.)"],
	"story.lake_3": ["金色，一條一條？原來橋沒有畫錯，是我沒有畫風。", "Gold, in strips? So the bridge was right all along. What I forgot to draw was the wind."],
	"story.late_1": ["我每晚走一圈湖，再抹好這幾張枱。欄杆那邊有人在畫畫，幫我叫她早點回家。", "Every night I walk once round the lake, then I wipe these tables. There is a girl drawing by the rail. Tell her from me not to stay too late."],
	"story.late_2": ["德叔叫我早點回家？他每晚都叫。你跟他說，畫完這盞燈就走。", "Uncle Tak wants me home early? He says so every night. Tell him I will go when this one lamp is drawn."],
	"story.late_3": ["又是最後一盞燈？大橋有多少盞燈，她就可以畫多少晚。好，我等她。", "One last lamp again? That bridge has lamps enough for a whole year of nights. All right, I will wait for her."],
	"story.greet_1": ["我每日來跟水上那座觀音像打招呼。今日腳痛，走不過去。你到海邊幫我看看她，好嗎？", "Every day I come to greet the statue on the water. My foot hurts today. Would you go to the edge and look at her for me?"],
	"story.greet_2": ["（她站在海中間，水在她腳下發亮。你也跟她點了點頭。）", "(She stands in the middle of the sea, and the water shines at her feet. You nod to her as well.)"],
	"story.greet_3": ["還在？當然在。多謝你，我的腳好像也好了一點。", "Still there? Of course she is. Thank you. Even my foot feels a little better."],
	"story.wind_1": ["我在海邊跑，去是頂風，回來也是頂風。你看看那邊的白帆，風到底怎樣吹？", "I run into the wind going out, and into the wind coming back. Look at the white sail over there: how does it really blow?"],
	"story.wind_2": ["（白帆拉得很直，左邊在動，右邊也在動。兩邊都有風。）", "(The white sail is pulled tight. It moves on the left, and it moves on the right. There is wind from both sides.)"],
	"story.wind_3": ["兩邊都有風？那就不是我跑得慢。好，再跑一圈！", "Wind from both sides? Then it is not me being slow. Good. One more lap!"],
	"story.slide_1": ["哥哥說，滑梯沒有人才輪到我。我不夠高，看不見。你到欄杆幫我看看？", "My brother says it is my turn when the slide is free. I am too small to see over. Can you look from the fence for me?"],
	"story.slide_2": ["（橙色的滑梯沒有人，太陽把它曬得發亮。欄杆的門開着。）", "(Nobody is on the orange slide. It shines in the sun. The gate in the fence is open.)"],
	"story.slide_3": ["真的沒有人？不過一個人滑沒有意思。等你踢完波，過來幫我數三聲！", "Nobody at all? But it is boring alone. When your game is over, come and count to three for me!"],
	"story.book_1": ["有一本輪船的書，南岸的阿堅借了半年。你搭巴士過去，幫我問他看完沒有？", "Kin at South Shore has had our book about ships for half a year. If you take the bus there, ask him whether he has finished it."],
	"story.book_2": ["半年了？我每晚對着真的船看，一晚只看一頁。書在這裏，請你幫我還。", "Half a year? I read it next to the real ships, one page a night. Here it is. Please take it back for me."],
	"story.book_3": ["書裏還有沙，他真的在海邊看完。好，下次借他那本燈塔的。", "There is sand in it. He really did read it by the sea. Good. Next time he gets the one about lighthouses."],
	"story.grass_1": ["這條路的草，是我們街坊輪流淋水的。今晚風大，你到那邊看看，有沒有吹倒？", "We neighbours take turns watering the grass along this walk. It is windy tonight. Go and see whether it is still standing over there."],
	"story.grass_2": ["（風一到，整排草向同一邊彎；風一走，又一起站直。）", "(When the wind comes, the whole row of grass bends one way. When it goes, it stands up again.)"],
	"story.grass_3": ["自己站得直？那就不用管它了。人也是這樣，彎一彎，沒事的。", "It stands up by itself? Then we can leave it alone. People are the same. You bend a little, and you are fine."],
	"fit.own": ["自己的球衣", "Own kit"],
	"fit.tile": ["瓷磚", "Tile"],
	"fit.lantern": ["燈籠", "Lantern"],
	"fit.banyan": ["榕樹", "Banyan"],
	"fit.wave": ["碎石路", "Wave paving"],
	"fit.gold": ["街王", "Street king"],
	"rank.0": ["無名小卒", "Nobody"],
	"rank.1": ["街坊認得你", "Known face"],
	"rank.2": ["波地常客", "Regular"],
	"rank.3": ["區內紅人", "Local star"],
	"rank.4": ["地區之王", "King of the ground"],
	"city.0": ["無名小卒", "Nobody"],
	"city.1": ["街頭新人", "New name"],
	"city.2": ["街場好手", "Street player"],
	"city.3": ["全城知名", "Known all over town"],
	"city.4": ["街頭之王", "King of the street"]}
static var missing := {}
static func s(key: String, args: Array = []) -> String:
	if not TABLE.has(key): missing[key] = true; return key
	return Tx.fill(TABLE[key][Tx.col], args)
## Who comes next and what a win brings: the line under every button that starts a match.
static func brings(d: Dictionary, c: Dictionary) -> String:
	var lv := Tx.s("level." + str(c.level)); var gain := mini(Journey.WIN, Journey.TOP - Journey.rep(d, c.place))
	if Journey.is_king(d, c.place, c.sport): return s("card.next_king", [lv]) if gain <= 0 else s("card.next_king_rep", [lv, gain])
	return s("card.next", [lv, gain]) if gain > 0 else s("card.next_full", [lv])
## Text in lines no wider than w, for every card of the map and of the street: the only place where they are broken. No line begins with a mark that closes something or ends with one that opens it, and a word or a number in Latin letters stays whole. The last line is never one or two characters alone: then the line before it ends earlier, behind a mark if there is one.
const SHUT := "，。、？！：；）」』》〉】…—～％,.?!:;)%”’"
const OPEN := "（「『《〈【(“‘"
const LEAST := 4                           # characters on the last line, marks not counted; three behind a mark
static func lines(s: String, w: float, size: int) -> String:
	var out := PackedStringArray(); var line := ""
	for c: String in s:
		if line != "" and c != " " and Kit.width(line + c, size, Kit.body) > w:
			var t := line + c; var cut := line.length(); while cut > 0 and not _may(t[cut - 1], t[cut]): cut -= 1
			if cut == 0: cut = line.length()          # one word longer than the line
			out.append(line.left(cut)); line = line.substr(cut)
		line += c
	if not out.is_empty() and _count(line) < LEAST:
		var k := out.size() - 1; var t := out[k] + line; var best := 0
		for cut in range(out[k].length() - 1, t.length() * 2 / 5 - 1, -1):
			var mark := t.left(cut).strip_edges(false, true).right(1) in SHUT; if not _may(t[cut - 1], t[cut]) or _count(t.substr(cut)) < LEAST - int(mark) or Kit.width(t.substr(cut), size, Kit.body) > w: continue
			if mark: best = cut; break
			if best == 0: best = cut
		if best > 0: out[k] = t.left(best); line = t.substr(best)
	out.append(line); for i in out.size() - 1: out[i] = out[i].strip_edges(false, true)
	return "\n".join(out)
static func _count(s: String) -> int:
	var n := 0; for c: String in s: n += int(c != " " and not c in SHUT and not c in OPEN)
	return n
## May a line end after a and the next one begin with b?
static func _may(a: String, b: String) -> bool: return not (b == " " or b in SHUT or a in OPEN or _latin(a) and _latin(b))
static func _latin(c: String) -> bool: return c != " " and c.unicode_at(0) < 0x2E80
## A sound of the game's own, when the game is there.
static func ping(name_: String, v := 0.6) -> void: if Main.inst != null and Main.inst.sound != null: Main.inst.sound.play(name_, v)
## One of the small pictures of tools/pipeline/world_icons.py, r is half its side. All of them lie in one texture, so they are drawn in one go.
const ICONS := ["basketball", "football", "crown", "lock", "bus", "talk", "eye", "walk"]
static var tex: Texture2D
static func icon(c: CanvasItem, name_: String, at: Vector2, r: float, a := 1.0) -> void:
	if tex == null: tex = load("res://assets/world/icons.png")
	c.draw_texture_rect_region(tex, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(ICONS.find(name_) * 96 + 1, 1, 94, 94), Color(1, 1, 1, a))
