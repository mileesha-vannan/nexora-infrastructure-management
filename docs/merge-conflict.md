# Git Merge Conflict Resolution

## Problem

A planned merge conflict was created during the
Nexora Technologies DevOps project.

Two branches modified the same file:

feature/conflict-demo
main

## Cause

Both branches changed the contents of
docs/merge-conflict-demo.txt differently.

## Resolution

The conflicting file was reviewed and the final
approved production status was retained.

The resolved file was staged using git add and
committed successfully.

## Verification

The following commands were used:

git status
git log --oneline --graph

The merge conflict was resolved successfully.

