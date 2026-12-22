"""
Every line of text that isn't tied to one view. Goes into the TEXT sheet as
(key, line); if a key has several lines the game picks one at random.
"""

PLACES = ['FLAT', 'STAIR', 'SHED', 'FRONT', 'BACK', 'POOL', 'AERO', 'CITY', 'MALL', 'DIV', 'VAL', 'SAND', 'NULL']

BANK = {
    # the journal: how it started
    'open_FLAT': [
        "I was in the flat but the hall was too long.",
        "It started in my room. The door was open.",
        "I was standing at the end of my bed looking at the shape I'd left in it.",
    ],
    'open_STAIR': [
        "I was on the stairs in our block, going down. I don't know how long I'd been going down.",
    ],
    'open_SHED': [
        "I was in Dad's shed. The car was there under the strip light.",
    ],
    'open_FRONT': [
        "I was in a front room I've never been in, at about four in the afternoon.",
        "It was a house like my nan's but it wasn't my nan's. The telly was on the test card.",
    ],
    'open_BACK': [
        "I was in some yellow rooms at the back of a house. The carpet was wet.",
    ],
    'open_POOL': [
        "I was at the baths and there was nobody else there. The water was only up to my ankles.",
        "It started at a swimming pool.",
    ],
    'open_AERO': [
        "I was on a green hill like the one on the computer at school.",
    ],
    'open_CITY': [
        "I was in a town in the fog. The signs weren't in English.",
        "It started at a crossing in a city I didn't know. The green man was on.",
    ],
    'open_MALL': [
        "I was in a shopping centre with all the lights on and nobody in it.",
    ],
    'open_DIV': ['I was outside my own window, on a path up in the sky.'],
    'open_VAL': ['I was in a garden with hedges, in the evening.'],
    'open_NULL': ["I woke up and couldn't move."],

    # the journal: then I was somewhere else
    'zone_FLAT': ["Then I was back in the flat.", "Then I was home, more or less."],
    'zone_STAIR': ["Then I was on our stairs, counting floors.", "Then the stairs, again."],
    'zone_SHED': ["Then I was in Dad's shed.", "Then the shed, and the car."],
    'zone_FRONT': ["Then a front room, very bright, carpet the colour of tea.", "Then somebody's house."],
    'zone_BACK': ["Then the yellow rooms.", "Then a lot of yellow rooms, all the same."],
    'zone_POOL': ["Then the baths.", "Then tiles and warm water."],
    'zone_AERO': ["Then the green hill with the bubbles.", "Then the hill and the glass dome."],
    'zone_CITY': ["Then the town in the fog.", "Then the city. Fog and signs."],
    'zone_MALL': ["Then the shopping centre.", "Then the shopping centre, with the music on."],
    'zone_DIV': ["Then the tiles in the sky.", "Then outside, high up, on the path."],
    'zone_VAL': ["Then the garden.", "Then the garden with the big chair."],
    'zone_SAND': ["Then a sandpit with blocks the size of houses.", "Then the sandpit."],
    'zone_NULL': ["Then I was in bed and couldn't move."],

    # the journal: what happened
    'event_lucid': ["I looked at my watch twice and it said two different things, so I knew."],
    'event_driver_seen': ["There was somebody in a red hood a long way off. I didn't go towards them."],
    'event_driver': ["The red hood got close. I don't remember the bit after that."],
    'event_stair_done': ["I got all the way down to G and out into the yard."],
    'event_stair_wrong': ["The number on the wall went back to 7 at least once."],
    'event_quake': ["The shed went purple and cold, like Dad used to say it did."],
    'event_drove': ["I sat in the car and it took me somewhere."],
    'event_page': ["I found another one of Dad's pages."],
    'event_westwinds': ["I said the word off the boot badge and a wall went."],
    'event_paralysis': ["Near the end I couldn't move again."],
    'event_sat': ["It sat on me."],
    'event_confront': ["I turned my head and looked at it."],
    'event_false_awake': ["I thought I'd woken up and I hadn't."],
    'event_fell': ["I stepped off the edge."],
    'event_lift': ["I took the lift with no walls."],
    'event_otherworld': ['Later on everything went a rusty colour.'],

    # the journal: how it ended
    'close_woke': ['Then I woke up properly. I checked twice.', 'Then it was morning.'],
    'close_fell': ["I woke up with my leg kicking."],
    'close_driver': [
        "Then I was awake and the duvet was on the floor.",
        "I don't remember anything after that until the alarm.",
    ],
    'close_alarm': ["The alarm went before I got anywhere."],
    'close_awake': ['The landing light was on. It was just the coat.'],

    # before the first night
    'prologue_1': ["In October 1985 somebody left a car at Dad's filling station and never came back for it."],
    'prologue_2': ['They had a red coat on with the hood up, so Dad never got a look at them. He pushed the car into the shed and put a sheet over it.'],
    'prologue_3': ['He had it for eighteen years. He kept notes about it, but he never let you read them.'],
    'prologue_4': ['He died this spring. You got the shed, the car and his coat.'],
    'prologue_5': ["You haven't slept properly since."],

    # nights
    'night_open': [
        "You try counting. You get to about sixty.",
        "You turn the pillow over.",
        "You lie there listening to the fridge.",
        "A car goes past and its lights go across the ceiling.",
    ],
    'first_night': ['Your room, in the middle of the night. (Arrow keys to walk and turn, SPACE to look at things.)'],

    # walking about
    'bump': ["You can't go that way.", "It's a wall.", "The wall's warm."],
    'closer': ['Nothing much.', "You can't see anything there."],
    'closer_STAIR': ['Just the wall. It could do with a coat of paint.'],
    'closer_SHED': ["It's colder in here than outside."],
    'closer_FRONT': ["It's very clean in here."],
    'closer_POOL': ["The water's warm.", "Somebody's left a plastic chair in the water."],
    'closer_AERO': ['The grass feels like plastic.'],
    'closer_CITY': ["It's too foggy to see."],
    'closer_MALL': ["It's the same song again.", "There's a wet floor sign, but the floor's dry."],
    'closer_DIV': ['Sky.', "It's a long way down."],
    'closer_VAL': ['Somebody looks after this hedge.', "Garden gnomes. They're all facing the same way."],
    'lift': ['You press the down button and it goes up.', "It goes up. There's nothing to hold on to."],

    # the stairwell
    'caption': [
        "you have been here before",
        "this is not the way down",
        "it's ok you can stay",
        "who left the light on",
        "they moved the floors around",
        "nobody lives on 4",
    ],
    'stair_ground': ["Ground floor. The door's open and you can see Dad's shed across the yard."],

    # the car
    'car_quake': ["The dashboard's gone purple and nothing's switched on. You can't see the shed through the windscreen any more."],
    'car_still': [
        "The wheel won't turn. The clock on the dashboard says ten past four.",
        "You sit there for a bit. It smells of Dad's coat.",
    ],
    'car_drive': ['You hold the wheel and think about where you want to go.'],

    # the driver
    'driver_lucid': ["You look straight into the hood and there's nobody in there. Then the coat's gone as well."],

    # the raycast places
    'westwinds': ["There's a draught. One of the walls has gone."],
    'ray_door_pool': ["You can smell chlorine. It's the baths."],
    'ray_door_flat': ["It's your bedroom door, but you're on the wrong side of it."],
    'ray_door_front': ["The blue door opens into somebody's hallway."],
    'ray_open_BACK': ["The carpet's soaking.", 'More yellow rooms.'],
    'ray_open_SAND': ['A sandpit, with a fence round it.', "It's hot out here."],
    'ray_1': ['Yellow wallpaper.'],
    'ray_2': ["There's a damp patch here.", 'A plug socket, halfway up the wall.'],
    'ray_4': ["There's a damp patch here."],
    'ray_3': ["A door."],
    'ray_5': ["There's nothing there. You can see stars."],
    'ray_6': ['A face in the wall, with its eyes shut.'],
    'ray_7': ["This one's got its mouth open."],
    'ray_8': ["A plaque. It's too worn to read."],
    'ray_9': ["Stone. It's wet."],
    'ray_10': ["There's a door at the end."],
    'ray_11': ['A giant toy block with a Q on it.'],
    'ray_12': ['A block with a 4 on it.'],
    'ray_13': ['An E. You had blocks like these.'],
    'ray_14': ["This one's got an & on it."],
    'ray_15': ['A painted fence.'],
    'ray_16': ["There's a small blue door in the fence."],

    # the watch
    'check_same': ['It says the same both times, so you could be awake.'],
    'check_changed': ['The time keeps changing. This is a dream.'],
    'check_lucid': ["The time keeps changing. You know you're dreaming now. You could take Dad's car out."],

    # after half past four
    'otherworld': ["It's all gone a rusty colour. It must be getting late.", 'Everything looks brown, like an old photo.'],

    # paralysis
    'para_coming': ['Your arms feel heavy. It usually happens about now.'],
    'para_onset': ["You're just dropping off when you find you can't move. The door's open."],
    'para_wake': [
        "You're awake but you can't move. There's somebody in the doorway.",
        "You can open your eyes, but you can't move anything else.",
    ],
    'para_move': ['You move one toe.', 'You get a finger to move.'],
    'para_free': ['Your foot kicks, and then you can move again.'],
    'para_sat': ["It sits on your chest. You can't breathe."],
    'confront_notyet': ["It falls apart while you're looking at it. You still don't know what it was. Maybe Dad did."],

    # waking up, or not
    'fa_enter': ['You wake up, and it looks like morning. Better have a look round before you get up.'],
    'fa_fooled': ["You get up, and the floor's warm and soft. You're still asleep."],
    'fa_caught': ["The time keeps changing. You're still asleep."],
    'fa_real': ["It says the same both times. You're awake."],

    # the end
    'end_coat': ["The landing light's on. It's a red coat, hanging on the back of your door."],
    'end_coat2': ["It's Dad's. You put it there yourself, after the funeral."],
    'end_shed': ["In the morning you go down and open the shed. The car's still there. There's a crack across the windscreen."],
    'end_car': ['You put his coat on and sit in the car for a while. Nothing happens. The clock still says ten past four.'],
}


def rows():
    for k, lines in BANK.items():
        for line in lines:
            yield k, line
