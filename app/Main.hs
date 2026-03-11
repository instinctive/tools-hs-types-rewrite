module Main (main) where

import LensRewrite (processFile)

main :: IO ()
main = interact processFile
