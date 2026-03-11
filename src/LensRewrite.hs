module LensRewrite (processFile, processLine) where

import Control.Monad (guard, when)
import Data.Char (isSpace)
import Data.List (dropWhileEnd)
import Data.Void (Void)
import Text.Megaparsec
import Text.Megaparsec.Char

type Parser = Parsec Void String

processFile :: String -> String
processFile = unlines . map processLine . lines

processLine :: String -> String
processLine line = case parseMaybe lensParser line of
  Just result -> result
  Nothing     -> line

trim :: String -> String
trim = dropWhileEnd isSpace . dropWhile isSpace

-- Strip redundant outer parentheses from a type expression
stripParens :: String -> String
stripParens s =
  let s' = trim s
  in case s' of
    '(':_ | last s' == ')' && balanced (tail (init s')) -> trim (tail (init s'))
    _ -> s'
  where
    balanced = go (0 :: Int)
    go 0 [] = True
    go _ [] = False
    go d ('(':cs) = go (d+1) cs
    go 0 (')':_) = False
    go d (')':cs) = go (d-1) cs
    go d (_:cs) = go d cs

-- Wrap in parens if the type has multiple top-level atoms
addParens :: String -> String
addParens s
  | hasTopLevelSpace s = "(" ++ s ++ ")"
  | otherwise = s
  where
    hasTopLevelSpace = go (0 :: Int) . dropWhile isSpace
    go _ [] = False
    go 0 (c:_) | isSpace c = True
    go d ('(':cs) = go (d+1) cs
    go d (')':cs) = go (d-1) cs
    go d ('[':cs) = go (d+1) cs
    go d (']':cs) = go (d-1) cs
    go d (_:cs) = go d cs

-- Collect characters until the end parser matches at nesting depth 0
collectUntil :: Parser a -> Parser String
collectUntil end = trim <$> go (0 :: Int)
  where
    go 0 = ([] <$ lookAhead (try end)) <|> step 0
    go d = step d
    step d = do
      c <- anySingle
      let d' = case c of
                 '(' -> d + 1
                 ')' -> d - 1
                 '[' -> d + 1
                 ']' -> d - 1
                 _   -> d
      when (d' < 0) empty
      rest <- go d'
      return (c : rest)

-- Parse a Haskell identifier
ident :: Parser String
ident = (:) <$> (letterChar <|> char '_')
            <*> many (alphaNumChar <|> char '_' <|> char '\'')

-- Parse a functor-style lens type signature and rewrite it
lensParser :: Parser String
lensParser = do
  hspace
  name <- ident
  hspace
  _ <- string "::"
  hspace
  _ <- string "Functor"
  hspace1
  fvar <- ident
  hspace
  _ <- string "=>"
  hspace
  -- (A -> f B)
  _ <- char '('
  hspace
  a <- collectUntil (string "->")
  _ <- string "->"
  hspace
  fv1 <- ident
  guard (fv1 == fvar)
  hspace1
  b <- collectUntil (char ')')
  _ <- char ')'
  hspace
  -- -> S -> f T
  _ <- string "->"
  hspace
  s <- collectUntil (string "->")
  _ <- string "->"
  hspace
  fv2 <- ident
  guard (fv2 == fvar)
  hspace1
  t <- collectUntil eof
  eof

  let a' = stripParens a
      b' = stripParens b
      s' = stripParens s
      t' = stripParens t

  return $ if a' == b' && s' == t'
    then name ++ " :: Lens' " ++ addParens s' ++ " " ++ addParens a'
    else name ++ " :: Lens " ++ addParens s' ++ " " ++ addParens t'
              ++ " " ++ addParens a' ++ " " ++ addParens b'
