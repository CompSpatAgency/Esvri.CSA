# Esvri.CSA

Computational Spatial Agency

if you just want to see it run the ISO's already in here. Install QEMU and run `Start-Esvri.cmd` on Windows or `sh start` on Linux. Click inside the window. H hides the controls and brings them back.

## How I got here

how much of what you do with a computer would you have ever thought to do had you not already seen somebody else do it?

I mean give somebody the hardware we have available today, without ever having seen or experienced what anybody else had done with it.. would they have even thought to use a screen the way we do?

Id been messing around with wikilinks and backlinks like you use in Obsidian for quite awhile.

Say ive got something in one of my notes that has something to do with whats in another one. Well i can already get to that note and once im there i can find out what other notes have made a reference to it.

what i got to wondering was why couldnt i establish what i wanted done when you followed that relationship?

I ended up calling those connections tethers.

Before i started on this one id already spent quite awhile working with Python and alot of Rust. My team and I had gotten pretty far along with EsvriCore and EsvriTIG.

With EsvriCore we got into memory, interrupts, the privilege rings of the processor and what had access to what.

That little world you can move around in when you run the ISO is running in Ring 3. One of the things i got curious about was how much of the machine do i really need to give it access to just to get that picture on the screen?

EsvriTIG was short for Typed Instruction Graph. Thats where we got into having one instruction depend on the result of another one somewhere else in the graph.

And we had that working

But here i am trying to figure out how to get things to execute thru relationships and im still going back into Rust to tell the machine how to understand those relationships.

why am I writting this in Rust?

So i ditched Rust for this one and started writting x86-64 assembly by hand.

One of the things i ran across in all the research i was doing was a form of medieval writing called a catena. They'd take what different people had written about the same passage and string it all together. I was already calling the connections tethers so when i looked up catena and saw it meant “chain” i figured that made sense

The Loom is what i ended up calling the part that reads the Catena and works thru those relationships.

And then i started questioning the assembly too..

i mean if i can establish what i want done thru the relationships in the Catena, where to go get whatever it needs from somewhere else and what i want back when its done.. why am I still going back into assembly and writting the very thing thats supposed to understand all that in the first place?

how much of that can i get Esvri to put together itself?

We've gotten Esvri to put together a Reader that can work thru some of the earlier definitions we wrote. Thats in here too. It runs separately. The world still uses the Loom.

We still had to write the part that understands how to put that Reader together.

well how much of that can we get it to put together too?
