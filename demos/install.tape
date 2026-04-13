# VHS tape: clean install of kalypso-claude-workflow
# Regenerate with:  vhs demos/install.tape

Output demos/install.gif
Output demos/install.cast

Set Shell "bash"
Set FontSize 14
Set Width 1000
Set Height 600
Set Theme "Dracula"
Set TypingSpeed 40ms

Type "git clone https://github.com/Kalypsokichu-code/kalypso-claude-workflow.git"
Enter
Sleep 1s
Type "cd kalypso-claude-workflow"
Enter
Sleep 500ms
Type "make install-force"
Enter
Sleep 4s
Type "ls ~/.claude/"
Enter
Sleep 2s
