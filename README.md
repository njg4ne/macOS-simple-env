# MacOS Simple ENV

The purpose of this script is to make a simple setup for automatically setting MacOS system environment variables based on a csv file. Credit for this idea goes to redditor [
eric_of_the_internet](https://www.reddit.com/user/eric_of_the_internet/) in this [thread](https://www.reddit.com/r/MacOS/comments/12ryky5/add_systemwide_environmentvariables_in_macos/).

## Who wrote this?

AI under my direction and from the ideas of [
eric_of_the_internet](https://www.reddit.com/user/eric_of_the_internet/).

## Is this safe?

I provide no garauntees, but it looks safe to me. Read it yourself if you feel concerned about our AI overlords.

## Getting Started

1. Download or clone the repository
2. Open a terminal and navigate to the repository root
3. `chmod 700 install.awk`
4. `./install.awk`
5. Magic

## What this does

1. Creates a csv spreadsheet in your home directory
2. Creates an awk script in your home directory to pull key value pairs from this spreadsheet and set them as environment variables
3. Creates an Apple script that runs this this script and installs it as an Application to your mac
4. Adds the new app as a login item so that it runs when you login to your mac
5. Runs the script once to set the environment at install time

## Why is this needed?

1. A naiive approach to setting environment variables is to set them in the startup script `~/.profile` to let your default `zsh` terminal shell learn about them every time you use it.
2. This is great for setting the environment in your terminal, but useless for setting the variables used when you open a GUI application such as Google Chrome, Microsoft Word, or Visual Studio Code

> [!TIP]
> You can also run the application manually using Spotlight Search or from Finder

> [!TIP]
> Test your environment by opening the terminal and running `echo $VARIABLENAME`

> [!NOTE]
> Each time you edit the csv file, you need to rerun the application

> [!NOTE]
> If you opened an application under the old environment, you need to restart the application after changing the environment to see the changes

> [!WARNING]
> I don't think you can set the special `PATH` variable with this method; doing so would probably cause unintended effects, too
