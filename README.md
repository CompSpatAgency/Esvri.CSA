# moving back to hardware

something i probably shouldve mentioned when i first put this up here..

im bringing this repo together from work my team and i have been doing locally for quite awhile. alot of what youll see making its way in here is work weve already done and are just now getting around to making public.

id like to bring it over in stages as we get the architecture compiled and give you some idea of how we got from one thing to the next and why we decided to do some of the things we did along the way.

so bear with us. theres only a few of us and we're doing all of this without any funding.

at this point in development we were already booting into the world, moving around in it and had gotten quite a bit of what we wanted working thru the Catena.

moving back onto actual hardware was the next logical step.

we'd been thru quite a bit of this before with EsvriCore and EsvriTIG so we had a pretty good idea of what we were going to run into. what i was curious about this time was how much of what we'd previously written to get us there could be established thru the relationships in the Catena itself.

and how much of that assembly were we still going to need to write.

one of the things about working in a virtual machine is you get pretty familiar with whats going to be there when you turn it on. hell for the most part youre the one that put it there.

well what happens when i put Esvri on a usb and stick it in the side of a laptop?

I know which usb i put it on. I know which side of the laptop i plugged it into and whats supposed to be on it.

how much of that can Esvri find out for itself?

We started getting into what information was already available to us from the time the machine was turned on. What the firmware had already established about the hardware, what it was willing to let us use and how much of that information we could still depend on once we took over.

something else id gotten pretty particular about by this point was knowing where an answer came from.

you can ask two entirely different things and get the same answer. Somewhere down the line one of those answers might change and if ive established a relationship with the wrong one i may never know it until i actually need it to do something.

we'd already run into that several times working with the Catena.

and now we're talking about memory addresses on somebody's actual computer.

So we spent quite a bit of time with a little 64mb partition on a usb drive and a Lenovo laptop.

At first all i wanted Esvri to do was tell me what it could establish about how it got there. Then whether or not it could go back to that same place and get the rest of what it needed without having to go looking thru everything else i had plugged into or installed on the laptop.

we got that working and moved on to the display.

Now i can take a picture of whats on my screen and tell you with quite a bit of certainty that i have a display lol.

but which one is Esvri looking at? Is it the one im looking at? and just because we've established a relationship with something that can tell us where that display is does that mean we should be able to write to it?

i wanted those to be two separate things.

We got to where we could withdraw the tether that allowed us to use the display and still have everything we knew about that display available to us.

put it back and we could use it again.

Somewhere in the middle of all this we ended up with a little red 1 on a blue background in the top right corner of my screen.

984 pixels.

We'd already had an entire world rendering in QEMU and here we were trying to get 984 pixels on a laptop.

There was quite a bit more going on behind that little 1 though. By then Esvri had established where it came from, gotten the rest of itself off the usb, worked thru the relationships it needed from the Catena and established where everything was going to go in memory.

we were still handing control back to the firmware when we were done.

the next part was keeping it.

Something i thought was interesting when we got around to this was how much wed already established in the Catena that we werent taking advantage of yet.

why do i need a keyboard to see the ground?

I understand needing something to tell Esvri i want to walk across it but why does whether or not i have a working keyboard have anything to do with the ground being there when i get there?

we'd already established what could get that first picture started without any input from me. We were stopping it somewhere else before it ever got the opportunity to do it.

We got thru the firmware handoff, took over the memory mappings, interrupts and timing and got the world running in Ring 3 on the Lenovo.

Theres still quite a bit of handwritten assembly involved in all of this. The Loom reads the relationships and theres still things we have to supply for it to actually do anything with what it gets back.

how much of that we can eventually have Esvri supply itself is something we'll probably be working on for quite awhile.

November 25th 2026

at 11:29 PM Central that night i wrote that i had the world running on my HP and could interact with it. that was before Esvri.


Then that little world you can move around in when you run the ISO in here came up on my laptop for the first time under Esvri's own control.

Same sky, same sun, same ground and there i was sitting at 0,0,0 watching a little number in the top right corner of the screen change to make sure everything was still running.

I can walk around in the one in QEMU.

on the Lenovo i can stand in one spot and look at the ground.

took considerably more work to stand still.

![Esvri on the Lenovo](first-hardware/first-boot.jpg)

[how i got here](Origins.md) · [Lenovo](first-hardware/)
