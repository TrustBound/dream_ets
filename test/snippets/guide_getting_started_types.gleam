//// Guide: Getting started, step 4
////
//// A table with Int keys and Float values, made with the built-in encoders.

import dream_ets/config.{create, key, new, value}
import dream_ets/encoders.{
  float_decoder, float_encoder, int_decoder, int_encoder,
}
import dream_ets/operations.{get, set}
import dream_ets/table.{type EtsError, type Table}
import gleam/option.{type Option}
import gleam/result.{try}

pub fn create_prices() -> Result(Table(Int, Float), EtsError) {
  new("product_prices")
  |> key(int_encoder, int_decoder())
  |> value(float_encoder, float_decoder())
  |> create()
}

pub fn price_of_product_42() -> Result(Option(Float), EtsError) {
  use prices <- try(create_prices())
  use Nil <- try(set(prices, 42, 9.99))
  get(prices, 42)
}
