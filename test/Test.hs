module Main (main) where

import Test.Hspec
import LensRewrite (processLine)

main :: IO ()
main = hspec $ do
  describe "monomorphic (Lens')" $ do
    it "rewrites the CLAUDE.md example" $
      processLine "bldgWorker :: Functor f => (Maybe (Meeple pid Worker) -> f (Maybe (Meeple pid Worker))) -> Bldg pid -> f (Bldg pid)"
        `shouldBe` "bldgWorker :: Lens' (Bldg pid) (Maybe (Meeple pid Worker))"

    it "rewrites simple types" $
      processLine "foo :: Functor f => (Int -> f Int) -> Bar -> f Bar"
        `shouldBe` "foo :: Lens' Bar Int"

    it "rewrites type variables" $
      processLine "baz :: Functor f => (a -> f a) -> s -> f s"
        `shouldBe` "baz :: Lens' s a"

    it "handles parenthesized simple types in f position" $
      processLine "foo :: Functor f => (Maybe Int -> f (Maybe Int)) -> State -> f State"
        `shouldBe` "foo :: Lens' State (Maybe Int)"

    it "handles a different functor variable name" $
      processLine "foo :: Functor g => (Int -> g Int) -> Bar -> g Bar"
        `shouldBe` "foo :: Lens' Bar Int"

  describe "polymorphic (Lens)" $ do
    it "rewrites when a /= b" $
      processLine "bar :: Functor f => (Int -> f String) -> Foo -> f Foo"
        `shouldBe` "bar :: Lens Foo Foo Int String"

    it "rewrites when s /= t" $
      processLine "bar :: Functor f => (Int -> f Int) -> Foo -> f Bar"
        `shouldBe` "bar :: Lens Foo Bar Int Int"

    it "rewrites when all four differ" $
      processLine "baz :: Functor f => (a -> f b) -> s -> f t"
        `shouldBe` "baz :: Lens s t a b"

  describe "passthrough" $ do
    it "passes through plain lines" $
      processLine "module Foo where"
        `shouldBe` "module Foo where"

    it "passes through empty lines" $
      processLine ""
        `shouldBe` ""

    it "passes through non-lens type signatures" $
      processLine "foo :: Int -> String"
        `shouldBe` "foo :: Int -> String"

    it "passes through signatures with other constraints" $
      processLine "foo :: Applicative f => (Int -> f Int) -> Bar -> f Bar"
        `shouldBe` "foo :: Applicative f => (Int -> f Int) -> Bar -> f Bar"

    it "passes through if functor var doesn't match" $
      processLine "foo :: Functor f => (Int -> g Int) -> Bar -> f Bar"
        `shouldBe` "foo :: Functor f => (Int -> g Int) -> Bar -> f Bar"

  describe "processLine preserves non-matching structure" $ do
    it "passes through lines with extra arrows" $
      processLine "foo :: Functor f => (Int -> f Int) -> Bar -> Baz -> f Bar"
        `shouldBe` "foo :: Functor f => (Int -> f Int) -> Bar -> Baz -> f Bar"

    it "handles nested parens in types" $
      processLine "foo :: Functor f => (Map (Set k) v -> f (Map (Set k) v)) -> Config k v -> f (Config k v)"
        `shouldBe` "foo :: Lens' (Config k v) (Map (Set k) v)"
